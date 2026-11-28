pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../wallpaper"

Scope {
    id: themeDaemon

    // ─── Raw Palette Hex Values (Catppuccin Mocha defaults) ─────────────────
    property string rawBg: "#181825"
    property string rawSurface: "#1e1e2e"
    property string rawSurfaceHigh: "#313244"
    property string rawOnSurface: "#cdd6f4"
    property string rawOnSurfaceVar: "#a6adc8"
    property string rawOutline: "#6c7086"
    property string rawPrimary: "#89b4fa"
    property string rawSecondary: "#cba6f7"
    property string rawTertiary: "#94e2d5"
    property string rawError: "#f38ba8"
    property string rawWarning: "#f9e2af"
    property string rawPeach: "#fab387"
    property string rawGreen: "#a6e3a1"

    function withAlpha(alphaHex, hexColor) {
        if (!hexColor || hexColor.length < 7) return "#4d181825";
        return "#" + alphaHex + hexColor.substring(1);
    }

    // ─── Reactive Glassmorphic QML Colors ───────────────────────────────────
    readonly property color bgBase:          withAlpha("4d", rawBg)
    readonly property color bgElevated:      withAlpha("cc", rawBg)
    readonly property color bgPill:          withAlpha("4d", rawSurface)
    readonly property color bgHover:         withAlpha("80", rawSurfaceHigh)
    readonly property color bgHoverSoft:     withAlpha("66", rawSurfaceHigh)
    readonly property color bgTrack:         rawSurfaceHigh
    readonly property color border:          withAlpha("33", rawOnSurface)
    readonly property color borderSoft:      withAlpha("22", rawOnSurface)

    readonly property color textPrimary:     "#ffffff"
    readonly property color textBody:        rawOnSurface
    readonly property color textSecondary:   rawOnSurfaceVar
    readonly property color textMuted:       rawOutline

    readonly property color accent:          rawPrimary
    readonly property color accentSecondary: rawSecondary
    readonly property color accentTertiary:  rawTertiary
    readonly property color accentGreen:     rawGreen
    readonly property color accentYellow:    rawWarning
    readonly property color accentPeach:     rawPeach
    readonly property color accentRed:       rawError

    property string _lastWallpaper: ""

    Connections {
        target: WallpaperDaemon
        function onCurrentWallpaperChanged() {
            themeDaemon.updateFromWallpaper(WallpaperDaemon.currentWallpaper);
        }
    }

    Component.onCompleted: {
        if (WallpaperDaemon.currentWallpaper && WallpaperDaemon.currentWallpaper.length > 0) {
            updateFromWallpaper(WallpaperDaemon.currentWallpaper);
        }
    }

    function updateFromWallpaper(path) {
        if (!path || path.length === 0 || path === _lastWallpaper) return;
        _lastWallpaper = path;
        matugenProc.targetPath = path;
        if (!matugenProc.running) {
            matugenProc.running = true;
        }
    }

    function applyExternalThemes() {
        var bg = rawBg;
        var fg = rawOnSurface;
        var pri = rawPrimary;
        var sec = rawSecondary;
        var ter = rawTertiary;
        var err = rawError;
        var warn = rawWarning;
        var surf = rawSurfaceHigh;
        var muted = rawOutline;

        var priNoHash = pri.substring(1);
        var secNoHash = sec.substring(1);
        var surfNoHash = surf.substring(1);

        // 1. Update Kitty colors.conf and reload kitty
        var kittyConf =
            "background " + bg + "\n" +
            "foreground " + fg + "\n" +
            "cursor " + pri + "\n" +
            "cursor_text_color " + bg + "\n" +
            "selection_background " + surf + "\n" +
            "selection_foreground " + fg + "\n" +
            "url_color " + pri + "\n" +
            "active_border_color " + pri + "\n" +
            "inactive_border_color " + surf + "\n" +
            "color4 " + pri + "\n" +
            "color12 " + pri + "\n" +
            "color5 " + sec + "\n" +
            "color13 " + sec + "\n" +
            "color6 " + ter + "\n" +
            "color14 " + ter + "\n" +
            "color1 " + err + "\n" +
            "color9 " + err + "\n" +
            "color3 " + warn + "\n" +
            "color11 " + warn + "\n";

        var kittyB64 = Qt.btoa(unescape(encodeURIComponent(kittyConf)));

        // 2. Update btop dynamic.theme
        var btopTheme =
            "theme[main_bg]=\"" + bg + "\"\n" +
            "theme[main_fg]=\"" + fg + "\"\n" +
            "theme[title]=\"" + fg + "\"\n" +
            "theme[hi_fg]=\"" + pri + "\"\n" +
            "theme[selected_bg]=\"" + surf + "\"\n" +
            "theme[selected_fg]=\"" + pri + "\"\n" +
            "theme[inactive_fg]=\"" + muted + "\"\n" +
            "theme[graph_text]=\"" + rawOnSurfaceVar + "\"\n" +
            "theme[meter_bg]=\"" + surf + "\"\n" +
            "theme[proc_misc]=\"" + sec + "\"\n" +
            "theme[cpu_box]=\"" + pri + "\"\n" +
            "theme[mem_box]=\"" + ter + "\"\n" +
            "theme[net_box]=\"" + sec + "\"\n" +
            "theme[proc_box]=\"" + pri + "\"\n" +
            "theme[div_line]=\"" + surf + "\"\n" +
            "theme[temp_start]=\"" + ter + "\"\n" +
            "theme[temp_mid]=\"" + warn + "\"\n" +
            "theme[temp_end]=\"" + err + "\"\n" +
            "theme[cpu_start]=\"" + ter + "\"\n" +
            "theme[cpu_mid]=\"" + pri + "\"\n" +
            "theme[cpu_end]=\"" + sec + "\"\n" +
            "theme[free_start]=\"" + ter + "\"\n" +
            "theme[free_mid]=\"" + pri + "\"\n" +
            "theme[free_end]=\"" + sec + "\"\n" +
            "theme[cached_start]=\"" + pri + "\"\n" +
            "theme[cached_mid]=\"" + sec + "\"\n" +
            "theme[cached_end]=\"" + ter + "\"\n" +
            "theme[available_start]=\"" + warn + "\"\n" +
            "theme[available_mid]=\"" + rawPeach + "\"\n" +
            "theme[available_end]=\"" + err + "\"\n" +
            "theme[used_start]=\"" + ter + "\"\n" +
            "theme[used_mid]=\"" + warn + "\"\n" +
            "theme[used_end]=\"" + err + "\"\n" +
            "theme[download_start]=\"" + ter + "\"\n" +
            "theme[download_mid]=\"" + pri + "\"\n" +
            "theme[download_end]=\"" + sec + "\"\n" +
            "theme[upload_start]=\"" + warn + "\"\n" +
            "theme[upload_mid]=\"" + rawPeach + "\"\n" +
            "theme[upload_end]=\"" + err + "\"\n";

        var btopB64 = Qt.btoa(unescape(encodeURIComponent(btopTheme)));

        var cmd =
            "mkdir -p ~/.config/kitty ~/.config/btop/themes ~/.cache/quickshell && " +
            "printf '%s' '" + kittyB64 + "' | base64 -d > ~/.config/kitty/colors.conf && " +
            "printf '%s' '" + btopB64 + "' | base64 -d > ~/.config/btop/themes/dynamic.theme && " +
            "(pkill -USR1 -x kitty || true) && " +
            "hyprctl keyword general:col.active_border 'rgba(" + priNoHash + "ee) rgba(" + secNoHash + "ee) 45deg' >/dev/null 2>&1 && " +
            "hyprctl keyword general:col.inactive_border 'rgba(" + surfNoHash + "aa)' >/dev/null 2>&1 || true";

        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    Process {
        id: matugenProc
        property string targetPath: ""
        command: [
            "matugen", "image", targetPath,
            "--json", "hex",
            "--dry-run",
            "--source-color-index", "0"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    var c = parsed.colors;
                    if (!c) return;
                    function pick(name, fallback) {
                        return (c[name] && c[name].dark && c[name].dark.color) ? c[name].dark.color : fallback;
                    }
                    themeDaemon.rawBg = pick("surface_container_lowest", pick("background", "#181825"));
                    themeDaemon.rawSurface = pick("surface_container", "#1e1e2e");
                    themeDaemon.rawSurfaceHigh = pick("surface_container_highest", "#313244");
                    themeDaemon.rawOnSurface = pick("on_surface", "#cdd6f4");
                    themeDaemon.rawOnSurfaceVar = pick("on_surface_variant", "#a6adc8");
                    themeDaemon.rawOutline = pick("outline", "#6c7086");
                    themeDaemon.rawPrimary = pick("primary", "#89b4fa");
                    themeDaemon.rawSecondary = pick("secondary", "#cba6f7");
                    themeDaemon.rawTertiary = pick("tertiary", "#94e2d5");
                    themeDaemon.rawError = pick("error", "#f38ba8");
                    themeDaemon.rawWarning = pick("tertiary_fixed", "#f9e2af");
                    themeDaemon.rawPeach = pick("secondary_fixed_dim", "#fab387");
                    themeDaemon.rawGreen = pick("tertiary", "#a6e3a1");

                    themeDaemon.applyExternalThemes();
                } catch (e) {}
            }
        }
    }
}
