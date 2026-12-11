#!/usr/bin/env python3
"""Central theme engine for dotfiles: resolves a preset or custom pywal-style
wallpaper palette (using Pillow color quantization), renders app templates
(Kitty, btop, Cava, Starship, GTK, Fastfetch, swayimg), reloads running apps,
and prints the active palette JSON to stdout.
"""

import argparse
import colorsys
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT_DIR = Path(__file__).resolve().parent
PALETTES_FILE = ROOT_DIR / "palettes.json"
TEMPLATES_DIR = ROOT_DIR / "templates"

HOME = Path.home()
CACHE_DIR = HOME / ".cache" / "quickshell"
LAST_WALLPAPER_FILE = CACHE_DIR / "last_wallpaper"
ICONS_DIR = HOME / ".local" / "share" / "icons"
COLLOID_SRC = ICONS_DIR / "Colloid-Purple-Dark"
COLLOID_WAL = ICONS_DIR / "Colloid-Wal-Dark"
COLLOID_ACCENT_RE = re.compile(r"#ba68c8", re.IGNORECASE)

COLLOID_WAL_INDEX = """[Icon Theme]
Name=Colloid-Wal-Dark
Comment=Dynamic wallpaper overlay for Colloid-Purple-Dark
Inherits=Colloid-Purple-Dark,hicolor
Example=folder

Directories=places/scalable
ScaledDirectories=places@2x/scalable

[places/scalable]
Size=64
Context=Places
MinSize=32
MaxSize=512
Type=Scalable

[places@2x/scalable]
Scale=2
Size=64
Context=Places
MinSize=32
MaxSize=512
Type=Scalable
"""

TARGETS = {
    "kitty.conf.tpl": [HOME / ".config" / "kitty" / "colors.conf"],
    "btop.theme.tpl": [HOME / ".config" / "btop" / "themes" / "dynamic.theme"],
    "cava.tpl": [HOME / ".config" / "cava" / "themes" / "dynamic"],
    "starship.toml.tpl": [HOME / ".config" / "starship.toml"],
    "gtk.css.tpl": [
        HOME / ".config" / "gtk-3.0" / "gtk.css",
        HOME / ".config" / "gtk-4.0" / "gtk.css",
    ],
    "fastfetch.jsonc.tpl": [HOME / ".config" / "fastfetch" / "config.jsonc"],
    "swayimg.lua.tpl": [HOME / ".config" / "swayimg" / "colors.lua"],
}


def hex_to_rgb(hex_color: str) -> tuple[int, int, int]:
    h = (hex_color or "#181825").lstrip("#")
    if len(h) < 6:
        return (24, 24, 37)
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def rgb_to_hex(r: float, g: float, b: float) -> str:
    clamp = lambda v: max(0, min(255, round(v)))
    return f"#{clamp(r):02x}{clamp(g):02x}{clamp(b):02x}"


def hls_to_hex(h: float, l: float, s: float) -> str:
    r, g, b = colorsys.hls_to_rgb(h % 1.0, max(0.0, min(1.0, l)), max(0.0, min(1.0, s)))
    return rgb_to_hex(r * 255.0, g * 255.0, b * 255.0)


def hue_dist(h1: float, h2: float) -> float:
    d = abs(h1 - h2) % 1.0
    return min(d, 1.0 - d)


def harmonize_color(
    base_dark: tuple[int, int, int],
    base_light: tuple[int, int, int],
    pri_hex: str,
    is_dark: bool,
    weight: float = 0.20,
) -> str:
    base = base_dark if is_dark else base_light
    pr, pg, pb = hex_to_rgb(pri_hex)
    return rgb_to_hex(
        base[0] * (1 - weight) + pr * weight,
        base[1] * (1 - weight) + pg * weight,
        base[2] * (1 - weight) + pb * weight,
    )


def _relative_luminance(r: float, g: float, b: float) -> float:
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def _tune_accent(h: float, s: float, is_dark: bool, monochrome: bool) -> str:
    if monochrome:
        return hls_to_hex(0.0, 0.88 if is_dark else 0.22, 0.0)
    tuned_s = max(0.58, min(0.92, s * 1.15))
    target_lum = 0.42 if is_dark else 0.16
    lo, hi = (0.35, 0.85) if is_dark else (0.18, 0.56)
    for _ in range(14):
        mid = (lo + hi) * 0.5
        r, g, b = colorsys.hls_to_rgb(h % 1.0, mid, tuned_s)
        if _relative_luminance(r, g, b) < target_lum:
            lo = mid
        else:
            hi = mid
    return hls_to_hex(h, (lo + hi) * 0.5, tuned_s)


def _pick_distinct(
    candidates: list[tuple[float, float, float, float]],
    chosen_hues: list[float],
    min_dist: float,
) -> tuple[float, float, float, float] | None:
    for item in candidates:
        _, h, _, _ = item
        if all(hue_dist(h, ch) >= min_dist for ch in chosen_hues):
            return item
    return None


def palette_from_wallpaper(wallpaper_path: str, is_dark: bool, save_last: bool = True) -> dict[str, str] | None:
    if wallpaper_path and Path(wallpaper_path).is_file():
        if save_last:
            CACHE_DIR.mkdir(parents=True, exist_ok=True)
            LAST_WALLPAPER_FILE.write_text(wallpaper_path, encoding="utf-8")
    elif save_last and LAST_WALLPAPER_FILE.exists():
        wallpaper_path = LAST_WALLPAPER_FILE.read_text(encoding="utf-8").strip()

    if not wallpaper_path or not Path(wallpaper_path).is_file():
        return None

    try:
        with Image.open(wallpaper_path) as img:
            small = img.convert("RGB")
            small.thumbnail((96, 96), Image.Resampling.BILINEAR)
            quantized = small.quantize(colors=24, method=Image.Quantize.MEDIANCUT)
            raw_palette = quantized.getpalette() or []
            counts = quantized.getcolors() or []
    except Exception:
        return None

    clusters: list[tuple[int, float, float, float]] = []
    for count, idx in counts:
        base = idx * 3
        if base + 2 >= len(raw_palette):
            continue
        r, g, b = raw_palette[base], raw_palette[base + 1], raw_palette[base + 2]
        h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
        clusters.append((count, h, l, s))

    if not clusters:
        return None

    # Dominant hue for subtle background/surface tinting
    clusters_by_count = sorted(clusters, key=lambda c: c[0], reverse=True)
    dom_h, dom_s = clusters_by_count[0][1], clusters_by_count[0][3]
    for _, h, l, s in clusters_by_count:
        if s >= 0.14 and 0.08 <= l <= 0.92:
            dom_h, dom_s = h, s
            break

    # Score vibrant, mid-tone clusters (pywal-style vivid color picking)
    scored: list[tuple[float, float, float, float]] = []
    for count, h, l, s in clusters:
        if s < 0.15 or l < 0.10 or l > 0.90:
            continue
        score = (count ** 0.45) * (0.25 + s * 1.8) * (1.0 - abs(l - 0.52) * 0.85)
        scored.append((score, h, l, s))
    scored.sort(key=lambda x: x[0], reverse=True)

    monochrome = len(scored) == 0
    if monochrome:
        primary_hex = _tune_accent(0.0, 0.0, is_dark, True)
        secondary_hex = hls_to_hex(0.0, 0.72 if is_dark else 0.36, 0.0)
        tertiary_hex = hls_to_hex(0.0, 0.58 if is_dark else 0.48, 0.0)
        tint_s = 0.0
    else:
        _, pri_h, _, pri_s = scored[0]
        chosen_hues = [pri_h]

        sec = _pick_distinct(scored[1:], chosen_hues, 0.11) or _pick_distinct(scored[1:], chosen_hues, 0.05)
        if sec:
            _, sec_h, _, sec_s = sec
        else:
            sec_h, sec_s = (pri_h + 0.16) % 1.0, pri_s
        chosen_hues.append(sec_h)

        ter = _pick_distinct(scored[1:], chosen_hues, 0.11) or _pick_distinct(scored[1:], chosen_hues, 0.05)
        if ter:
            _, ter_h, _, ter_s = ter
        else:
            ter_h, ter_s = (pri_h - 0.18) % 1.0, pri_s

        primary_hex = _tune_accent(pri_h, pri_s, is_dark, False)
        secondary_hex = _tune_accent(sec_h, sec_s, is_dark, False)
        tertiary_hex = _tune_accent(ter_h, ter_s, is_dark, False)
        tint_s = min(dom_s, 0.34)

    # Natural green from wallpaper if present, otherwise harmonized green
    green_cand = next((c for c in scored if 0.22 <= c[1] <= 0.44 and c[3] >= 0.30), None)
    if green_cand and not monochrome:
        green_hex = _tune_accent(green_cand[1], green_cand[3], is_dark, False)
    else:
        green_hex = harmonize_color((166, 227, 161), (55, 155, 45), primary_hex, is_dark, 0.18)

    if is_dark:
        bg = hls_to_hex(dom_h, 0.08, tint_s)
        surface = hls_to_hex(dom_h, 0.12, min(tint_s, 0.30))
        surface_high = hls_to_hex(dom_h, 0.20, min(tint_s, 0.26))
        on_surface = hls_to_hex(dom_h, 0.94, min(tint_s * 0.35, 0.12))
        on_surface_var = hls_to_hex(dom_h, 0.78, min(tint_s * 0.30, 0.12))
        outline = hls_to_hex(dom_h, 0.62, min(tint_s * 0.25, 0.12))
    else:
        bg = hls_to_hex(dom_h, 0.94, min(tint_s * 0.65, 0.24))
        surface = hls_to_hex(dom_h, 0.90, min(tint_s * 0.55, 0.20))
        surface_high = hls_to_hex(dom_h, 0.82, min(tint_s * 0.50, 0.18))
        on_surface = hls_to_hex(dom_h, 0.12, min(tint_s * 0.45, 0.20))
        on_surface_var = hls_to_hex(dom_h, 0.28, min(tint_s * 0.35, 0.18))
        outline = hls_to_hex(dom_h, 0.42, min(tint_s * 0.30, 0.16))

    return {
        "bg": bg,
        "surface": surface,
        "surfaceHigh": surface_high,
        "onSurface": on_surface,
        "onSurfaceVar": on_surface_var,
        "outline": outline,
        "primary": primary_hex,
        "secondary": secondary_hex,
        "tertiary": tertiary_hex,
        "error": harmonize_color((243, 120, 145), (210, 25, 57), primary_hex, is_dark),
        "warning": harmonize_color((249, 226, 175), (195, 125, 10), primary_hex, is_dark, 0.18),
        "peach": harmonize_color((250, 179, 135), (215, 95, 30), primary_hex, is_dark, 0.18),
        "green": green_hex,
    }


def render_templates(palette: dict[str, str]) -> None:
    for tpl_name, dest_paths in TARGETS.items():
        tpl_path = TEMPLATES_DIR / tpl_name
        if not tpl_path.exists():
            continue
        content = tpl_path.read_text(encoding="utf-8")
        for key, val in palette.items():
            content = content.replace(f"{{{{{key}}}}}", val)
        for dest_path in dest_paths:
            dest_path.parent.mkdir(parents=True, exist_ok=True)
            dest_path.write_text(content, encoding="utf-8")


def sync_icon_theme(accent_hex: str, is_dark: bool) -> None:
    """Recolor Colloid-Purple-Dark place SVGs into Colloid-Wal-Dark using the active accent."""
    src_scalable = COLLOID_SRC / "places" / "scalable"
    if not src_scalable.is_dir():
        return

    dst_places = COLLOID_WAL / "places"
    dst_scalable = dst_places / "scalable"
    dst_scalable.mkdir(parents=True, exist_ok=True)

    index_file = COLLOID_WAL / "index.theme"
    if not index_file.exists():
        index_file.write_text(COLLOID_WAL_INDEX, encoding="utf-8")

    scaled_link = COLLOID_WAL / "places@2x"
    if not scaled_link.exists() and not scaled_link.is_symlink():
        scaled_link.symlink_to("places")

    for entry in src_scalable.iterdir():
        target = dst_scalable / entry.name
        if entry.is_symlink():
            link_target = os.readlink(entry)
            if not target.is_symlink():
                if target.exists():
                    target.unlink()
                target.symlink_to(link_target)
        elif entry.suffix == ".svg":
            svg = entry.read_text(encoding="utf-8")
            recolored = COLLOID_ACCENT_RE.sub(accent_hex, svg)
            if not target.exists() or target.read_text(encoding="utf-8") != recolored:
                target.write_text(recolored, encoding="utf-8")

    if shutil.which("gtk-update-icon-cache"):
        subprocess.run(
            ["gtk-update-icon-cache", "-f", "-q", str(COLLOID_WAL)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )

    if shutil.which("gsettings"):
        # Briefly flip icon-theme so live GTK apps (e.g. Nemo) reload updated SVGs
        subprocess.run(
            ["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", "Colloid-Purple-Dark"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        subprocess.run(
            ["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", "Colloid-Wal-Dark"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        subprocess.run(
            [
                "gsettings",
                "set",
                "org.gnome.desktop.interface",
                "color-scheme",
                "prefer-dark" if is_dark else "prefer-light",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )


def reload_apps(palette: dict[str, str]) -> None:
    colors_conf = str(TARGETS["kitty.conf.tpl"][0])
    sockets = sorted(Path("/tmp").glob("kitty-rc*"))
    if sockets:
        for sock in sockets:
            subprocess.run(
                ["kitty", "@", "--to", f"unix:{sock}", "set-colors", "--all", "--configured", colors_conf],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=False,
            )
    else:
        subprocess.run(["pkill", "-USR1", "-x", "kitty"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)

    subprocess.run(["pkill", "-USR2", "-x", "cava"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)

    pri = palette["primary"].lstrip("#")
    sec = palette["secondary"].lstrip("#")
    surf = palette["surfaceHigh"].lstrip("#")
    hypr_lua = (
        "hl.config({ general = { col = { active_border = { colors = "
        f"{{'rgba({pri}ee)', 'rgba({sec}ee)'}}, angle = 45 }}, "
        f"inactive_border = 'rgba({surf}aa)' }} }} }})"
    )
    subprocess.run(["hyprctl", "eval", hypr_lua], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def preview_directory(dir_path: str, is_dark: bool) -> dict[str, list[str]]:
    """Extract and cache compact swatch arrays for all wallpapers in dir_path."""
    exts = {".png", ".jpg", ".jpeg", ".webp"}
    cache_file = CACHE_DIR / "wallpaper_palettes.json"
    cached: dict[str, dict] = {}
    if cache_file.exists():
        try:
            raw = json.loads(cache_file.read_text(encoding="utf-8"))
            if isinstance(raw, dict):
                cached = raw
        except (OSError, json.JSONDecodeError):
            cached = {}

    root = Path(dir_path)
    out: dict[str, list[str]] = {}
    updated = False

    if root.is_dir():
        for p in sorted(root.rglob("*")):
            if not p.is_file() or p.suffix.lower() not in exts:
                continue
            key = str(p)
            try:
                mtime = p.stat().st_mtime
            except OSError:
                continue
            entry = cached.get(key)
            if isinstance(entry, dict) and entry.get("mtime") == mtime and entry.get("dark") == is_dark and isinstance(entry.get("swatches"), list):
                out[key] = entry["swatches"]
                continue
            pal = palette_from_wallpaper(key, is_dark, save_last=False)
            if pal:
                swatches = [pal["bg"], pal["primary"], pal["secondary"], pal["tertiary"], pal["peach"], pal["green"]]
                out[key] = swatches
                cached[key] = {"mtime": mtime, "dark": is_dark, "swatches": swatches}
                updated = True

    if updated:
        CACHE_DIR.mkdir(parents=True, exist_ok=True)
        cache_file.write_text(json.dumps(cached), encoding="utf-8")

    return out


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply and sync dotfiles color theme.")
    parser.add_argument("--preset", default="", help="Preset id or 'wallpaper'")
    parser.add_argument("--wallpaper", default="", help="Wallpaper image path for dynamic palette")
    parser.add_argument("--light", action="store_true", help="Use light mode for wallpaper extraction")
    parser.add_argument("--preview-dir", default="", help="Print cached swatch palettes JSON for all wallpapers in dir")
    args = parser.parse_args()

    is_dark = not args.light

    if args.preview_dir:
        print(json.dumps(preview_directory(args.preview_dir, is_dark)))
        return 0

    palettes = json.loads(PALETTES_FILE.read_text(encoding="utf-8"))

    preset = args.preset
    if not preset:
        preset_file = CACHE_DIR / "theme_preset"
        preset = preset_file.read_text(encoding="utf-8").strip() if preset_file.exists() else "wallpaper"

    palette = None
    if preset == "wallpaper" or args.wallpaper:
        palette = palette_from_wallpaper(args.wallpaper, is_dark)
    elif preset in palettes:
        palette = {k: v for k, v in palettes[preset].items() if k != "name"}

    if not palette:
        return 1

    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    (CACHE_DIR / "palette.json").write_text(json.dumps(palette, indent=2), encoding="utf-8")
    render_templates(palette)
    sync_icon_theme(palette["primary"], is_dark)
    reload_apps(palette)
    print(json.dumps(palette))
    return 0


if __name__ == "__main__":
    sys.exit(main())
