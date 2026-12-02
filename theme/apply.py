#!/usr/bin/env python3
"""Central theme engine for dotfiles: resolves a preset or wallpaper palette,
renders app templates (Kitty, btop, Cava, Starship), reloads running apps,
and prints the active palette JSON to stdout.
"""

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent
PALETTES_FILE = ROOT_DIR / "palettes.json"
TEMPLATES_DIR = ROOT_DIR / "templates"

HOME = Path.home()
CACHE_DIR = HOME / ".cache" / "quickshell"
WAL_COLORS = HOME / ".cache" / "wal" / "colors.json"
WAL_BIN = HOME / ".local" / "bin" / "wal"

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
}


def hex_to_rgb(hex_color: str) -> tuple[int, int, int]:
    h = (hex_color or "#181825").lstrip("#")
    if len(h) < 6:
        return (24, 24, 37)
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def rgb_to_hex(r: float, g: float, b: float) -> str:
    clamp = lambda v: max(0, min(255, round(v)))
    return f"#{clamp(r):02x}{clamp(g):02x}{clamp(b):02x}"


def harmonize_red(pri_hex: str, is_dark: bool) -> str:
    base = (243, 120, 145) if is_dark else (210, 25, 57)
    pr, pg, pb = hex_to_rgb(pri_hex)
    w = 0.22
    return rgb_to_hex(
        base[0] * (1 - w) + pr * w,
        base[1] * (1 - w) + pg * w,
        base[2] * (1 - w) + pb * w,
    )


def palette_from_wallpaper(wallpaper_path: str, is_dark: bool) -> dict[str, str] | None:
    if wallpaper_path and WAL_BIN.exists():
        cmd = [str(WAL_BIN), "-i", wallpaper_path]
        if not is_dark:
            cmd.append("-l")
        cmd.extend(["-n", "-q", "-s", "-t"])
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)

    if not WAL_COLORS.exists():
        return None

    data = json.loads(WAL_COLORS.read_text(encoding="utf-8"))
    sp = data.get("special", {})
    c = data.get("colors", {})
    if "color0" not in c:
        return None

    primary = c.get("color6") or c.get("color4") or "#89b4fa"
    return {
        "bg": sp.get("background") or c.get("color0") or "#181825",
        "surface": c.get("color0") or "#1e1e2e",
        "surfaceHigh": c.get("color8") or "#313244",
        "onSurface": sp.get("foreground") or c.get("color15") or "#cdd6f4",
        "onSurfaceVar": c.get("color7") or "#a6adc8",
        "outline": c.get("color8") or "#6c7086",
        "primary": primary,
        "secondary": c.get("color5") or "#cba6f7",
        "tertiary": c.get("color4") or c.get("color2") or "#94e2d5",
        "error": harmonize_red(primary, is_dark),
        "warning": c.get("color3") or "#f9e2af",
        "peach": c.get("color11") or c.get("color3") or "#fab387",
        "green": c.get("color2") or "#a6e3a1",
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


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply and sync dotfiles color theme.")
    parser.add_argument("--preset", default="", help="Preset id or 'wallpaper'")
    parser.add_argument("--wallpaper", default="", help="Wallpaper image path for dynamic palette")
    parser.add_argument("--light", action="store_true", help="Use light mode for wallpaper extraction")
    args = parser.parse_args()

    is_dark = not args.light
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
    reload_apps(palette)
    print(json.dumps(palette))
    return 0


if __name__ == "__main__":
    sys.exit(main())
