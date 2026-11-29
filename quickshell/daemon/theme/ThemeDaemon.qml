pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../wallpaper"

Scope {
    id: themeDaemon

    // ─── Exposed Color Tokens (backed by Colors.qml) ───────────────────────
    readonly property color bgBase:          Colors.bgBase
    readonly property color bgElevated:      Colors.bgElevated
    readonly property color bgPill:          Colors.bgPill
    readonly property color bgHover:         Colors.bgHover
    readonly property color bgHoverSoft:     Colors.bgHoverSoft
    readonly property color bgTrack:         Colors.bgTrack
    readonly property color border:          Colors.border
    readonly property color borderSoft:      Colors.borderSoft
    readonly property color borderOuter:     Colors.borderOuter

    readonly property color textPrimary:     Colors.textPrimary
    readonly property color textBody:        Colors.textBody
    readonly property color textSecondary:   Colors.textSecondary
    readonly property color textMuted:       Colors.textMuted

    readonly property color accent:          Colors.accent
    readonly property color accentSecondary: Colors.accentSecondary
    readonly property color accentTertiary:  Colors.accentTertiary
    readonly property color accentGreen:     Colors.accentGreen
    readonly property color accentYellow:    Colors.accentYellow
    readonly property color accentPeach:     Colors.accentPeach
    readonly property color accentRed:       Colors.accentRed

    property string _lastWallpaper: ""
    property string activePreset: "wallpaper"
    property bool _presetLoaded: false
    property bool isDark: true
    property bool nightLightActive: false

    Process {
        id: nightProc
        command: ["hyprsunset", "-t", "4000"]
        running: themeDaemon.nightLightActive
    }

    function toggleNightLight() {
        nightLightActive = !nightLightActive;
    }

    function toggleDarkMode() {
        isDark = !isDark;
        Colors.isDark = isDark;
        var modeStr = isDark ? "dark" : "light";
        var gtkScheme = isDark ? "prefer-dark" : "prefer-light";
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p ~/.cache/quickshell && printf '%s' '" + modeStr + "' > ~/.cache/quickshell/theme_mode; " +
            "(command -v gsettings >/dev/null 2>&1 && gsettings set org.gnome.desktop.interface color-scheme '" + gtkScheme + "' || true)"
        ]);

        if (activePreset === "wallpaper" && WallpaperDaemon.currentWallpaper && WallpaperDaemon.currentWallpaper.length > 0) {
            updateFromWallpaper(WallpaperDaemon.currentWallpaper, true);
        } else if (!isDark) {
            // Switch to wallpaper light palette if currently on a dark-only static preset
            applyPreset("wallpaper");
        } else {
            applyPreset(activePreset);
        }
    }

    readonly property var presets: [
        {
            id: "wallpaper",
            name: "Wallpaper (Dynamic)",
            bg: Colors.rawBg, surface: Colors.rawSurface, surfaceHigh: Colors.rawSurfaceHigh,
            onSurface: Colors.rawOnSurface, onSurfaceVar: Colors.rawOnSurfaceVar, outline: Colors.rawOutline,
            primary: Colors.rawPrimary, secondary: Colors.rawSecondary, tertiary: Colors.rawTertiary,
            error: Colors.rawError, warning: Colors.rawWarning, peach: Colors.rawPeach, green: Colors.rawGreen
        },
        {
            id: "catppuccin",
            name: "Catppuccin Mocha",
            bg: "#181825", surface: "#1e1e2e", surfaceHigh: "#313244",
            onSurface: "#cdd6f4", onSurfaceVar: "#a6adc8", outline: "#6c7086",
            primary: "#89b4fa", secondary: "#cba6f7", tertiary: "#94e2d5",
            error: "#f38ba8", warning: "#f9e2af", peach: "#fab387", green: "#a6e3a1"
        },
        {
            id: "tokyo-night",
            name: "Tokyo Night",
            bg: "#16161e", surface: "#1a1b26", surfaceHigh: "#292e42",
            onSurface: "#c0caf5", onSurfaceVar: "#a9b1d6", outline: "#565f89",
            primary: "#7aa2f7", secondary: "#bb9af7", tertiary: "#7dcfff",
            error: "#f7768e", warning: "#e0af68", peach: "#ff9e64", green: "#9ece6a"
        },
        {
            id: "nord",
            name: "Nord",
            bg: "#242933", surface: "#2e3440", surfaceHigh: "#3b4252",
            onSurface: "#eceff4", onSurfaceVar: "#d8dee9", outline: "#616e88",
            primary: "#88c0d0", secondary: "#81a1c1", tertiary: "#8fbcbb",
            error: "#bf616a", warning: "#ebcb8b", peach: "#d08770", green: "#a3be8c"
        },
        {
            id: "gruvbox",
            name: "Gruvbox Dark",
            bg: "#1d2021", surface: "#282828", surfaceHigh: "#3c3836",
            onSurface: "#ebdbb2", onSurfaceVar: "#d5c4a1", outline: "#928374",
            primary: "#83a598", secondary: "#d3869b", tertiary: "#8ec07c",
            error: "#fb4934", warning: "#fabd2f", peach: "#fe8019", green: "#b8bb26"
        },
        {
            id: "dracula",
            name: "Dracula",
            bg: "#1e1f29", surface: "#282a36", surfaceHigh: "#44475a",
            onSurface: "#f8f8f2", onSurfaceVar: "#bfbfbf", outline: "#6272a4",
            primary: "#bd93f9", secondary: "#ff79c6", tertiary: "#8be9fd",
            error: "#ff5555", warning: "#f1fa8c", peach: "#ffb86c", green: "#50fa7b"
        },
        {
            id: "rose-pine",
            name: "Rosé Pine",
            bg: "#191724", surface: "#1f1d2e", surfaceHigh: "#26233a",
            onSurface: "#e0def4", onSurfaceVar: "#908caa", outline: "#6e6a86",
            primary: "#c4a7e7", secondary: "#ebbcba", tertiary: "#9ccfd8",
            error: "#eb6f92", warning: "#f6c177", peach: "#f6c177", green: "#31748f"
        },
        {
            id: "everforest",
            name: "Everforest",
            bg: "#232a2e", surface: "#2d353b", surfaceHigh: "#3d484d",
            onSurface: "#d3c6aa", onSurfaceVar: "#9da9a0", outline: "#7a8478",
            primary: "#a7c080", secondary: "#d699b6", tertiary: "#83c092",
            error: "#e67e80", warning: "#dbbc7f", peach: "#e69875", green: "#a7c080"
        }
    ]

    function savePreset(presetId) {
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p ~/.cache/quickshell && printf '%s' '" + presetId + "' > ~/.cache/quickshell/theme_preset"
        ]);
    }

    function applyPreset(presetId) {
        activePreset = presetId;
        savePreset(presetId);

        if (presetId === "wallpaper") {
            _lastWallpaper = "";
            if (WallpaperDaemon.currentWallpaper && WallpaperDaemon.currentWallpaper.length > 0) {
                updateFromWallpaper(WallpaperDaemon.currentWallpaper, true);
            }
            return;
        }

        for (var i = 0; i < presets.length; i++) {
            var p = presets[i];
            if (p.id === presetId) {
                Colors.rawBg = p.bg;
                Colors.rawSurface = p.surface;
                Colors.rawSurfaceHigh = p.surfaceHigh;
                Colors.rawOnSurface = p.onSurface;
                Colors.rawOnSurfaceVar = p.onSurfaceVar;
                Colors.rawOutline = p.outline;
                Colors.rawPrimary = p.primary;
                Colors.rawSecondary = p.secondary;
                Colors.rawTertiary = p.tertiary;
                Colors.rawError = p.error;
                Colors.rawWarning = p.warning;
                Colors.rawPeach = p.peach;
                Colors.rawGreen = p.green;
                applyExternalThemes();
                return;
            }
        }
    }

    Process {
        id: loadPresetProc
        command: ["sh", "-c", "cat ~/.cache/quickshell/theme_preset 2>/dev/null || echo 'wallpaper'"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var id = data.trim() || "wallpaper";
                themeDaemon._presetLoaded = true;
                themeDaemon.activePreset = id;
                if (id !== "wallpaper") {
                    themeDaemon.applyPreset(id);
                } else if (WallpaperDaemon.currentWallpaper && WallpaperDaemon.currentWallpaper.length > 0) {
                    themeDaemon.updateFromWallpaper(WallpaperDaemon.currentWallpaper, true);
                }
            }
        }
    }

    Connections {
        target: WallpaperDaemon
        function onCurrentWallpaperChanged() {
            if (themeDaemon._presetLoaded && themeDaemon.activePreset !== "wallpaper" && themeDaemon._lastWallpaper.length > 0) {
                // User explicitly switched wallpaper -> switch back to dynamic wallpaper theme
                themeDaemon.activePreset = "wallpaper";
                themeDaemon.savePreset("wallpaper");
            }
            if (themeDaemon.activePreset === "wallpaper") {
                themeDaemon.updateFromWallpaper(WallpaperDaemon.currentWallpaper, false);
            }
        }
    }

    function updateFromWallpaper(path, force) {
        if (!path || path.length === 0) return;
        if (!force && path === _lastWallpaper) return;
        _lastWallpaper = path;
        walProc.targetPath = path;
        if (!walProc.running) {
            walProc.running = true;
        }
    }

    function applyExternalThemes() {
        var bg = Colors.rawBg;
        var fg = Colors.rawOnSurface;
        var pri = Colors.rawPrimary;
        var sec = Colors.rawSecondary;
        var ter = Colors.rawTertiary;
        var err = Colors.rawError;
        var warn = Colors.rawWarning;
        var surf = Colors.rawSurfaceHigh;
        var muted = Colors.rawOutline;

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
            "theme[graph_text]=\"" + Colors.rawOnSurfaceVar + "\"\n" +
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
            "theme[available_mid]=\"" + Colors.rawPeach + "\"\n" +
            "theme[available_end]=\"" + err + "\"\n" +
            "theme[used_start]=\"" + ter + "\"\n" +
            "theme[used_mid]=\"" + warn + "\"\n" +
            "theme[used_end]=\"" + err + "\"\n" +
            "theme[download_start]=\"" + ter + "\"\n" +
            "theme[download_mid]=\"" + pri + "\"\n" +
            "theme[download_end]=\"" + sec + "\"\n" +
            "theme[upload_start]=\"" + warn + "\"\n" +
            "theme[upload_mid]=\"" + Colors.rawPeach + "\"\n" +
            "theme[upload_end]=\"" + err + "\"\n";

        var btopB64 = Qt.btoa(unescape(encodeURIComponent(btopTheme)));

        // 3. Update cava dynamic theme
        var cavaTheme =
            "[color]\n" +
            "background = 'default'\n" +
            "gradient = 1\n" +
            "gradient_count = 6\n" +
            "gradient_color_1 = '" + ter + "'\n" +
            "gradient_color_2 = '" + pri + "'\n" +
            "gradient_color_3 = '" + sec + "'\n" +
            "gradient_color_4 = '" + Colors.rawPeach + "'\n" +
            "gradient_color_5 = '" + warn + "'\n" +
            "gradient_color_6 = '" + err + "'\n";

        var cavaB64 = Qt.btoa(unescape(encodeURIComponent(cavaTheme)));

        var hyprLua = "hl.config({ general = { col = { active_border = { colors = {'rgba(" + priNoHash + "ee)', 'rgba(" + secNoHash + "ee)'}, angle = 45 }, inactive_border = 'rgba(" + surfNoHash + "aa)' } } })";

        var cmd =
            "mkdir -p ~/.config/kitty ~/.config/btop/themes ~/.config/cava/themes ~/.cache/quickshell && " +
            "printf '%s' '" + kittyB64 + "' | base64 -d > ~/.config/kitty/colors.conf && " +
            "printf '%s' '" + btopB64 + "' | base64 -d > ~/.config/btop/themes/dynamic.theme && " +
            "printf '%s' '" + cavaB64 + "' | base64 -d > ~/.config/cava/themes/dynamic && " +
            "(pkill -USR1 -x kitty || true) && " +
            "(pkill -USR2 -x cava || true) && " +
            "hyprctl eval \"" + hyprLua + "\" >/dev/null 2>&1 || true";

        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function hexToRgb(hex) {
        var h = (hex || "#181825").replace("#", "");
        return {
            r: parseInt(h.substring(0, 2), 16) || 0,
            g: parseInt(h.substring(2, 4), 16) || 0,
            b: parseInt(h.substring(4, 6), 16) || 0
        };
    }

    function rgbToHex(r, g, b) {
        function toH(v) {
            var s = Math.max(0, Math.min(255, Math.round(v))).toString(16);
            return s.length === 1 ? "0" + s : s;
        }
        return "#" + toH(r) + toH(g) + toH(b);
    }

    function harmonizeRed(priHex, isDark) {
        // Blend a base red (#f38ba8 in dark, #d20f39 in light) with 22% of the wallpaper's primary color
        var base = isDark ? { r: 243, g: 120, b: 145 } : { r: 210, g: 25, b: 57 };
        var pri = hexToRgb(priHex);
        var w = 0.22;
        return rgbToHex(
            base.r * (1 - w) + pri.r * w,
            base.g * (1 - w) + pri.g * w,
            base.b * (1 - w) + pri.b * w
        );
    }

    Process {
        id: walProc
        property string targetPath: ""
        command: [
            "sh", "-c",
            "~/.local/bin/wal -i \"$1\" " + (themeDaemon.isDark ? "" : "-l ") + "-n -q -s -t && cat ~/.cache/wal/colors.json",
            "wal", targetPath
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    var sp = parsed.special || {};
                    var c = parsed.colors || {};
                    if (!c.color0) return;

                    Colors.rawBg = sp.background || c.color0 || "#181825";
                    Colors.rawSurface = c.color0 || "#1e1e2e";
                    Colors.rawSurfaceHigh = c.color8 || "#313244";
                    Colors.rawOnSurface = sp.foreground || c.color15 || "#cdd6f4";
                    Colors.rawOnSurfaceVar = c.color7 || "#a6adc8";
                    Colors.rawOutline = c.color8 || "#6c7086";
                    Colors.rawPrimary = c.color6 || c.color4 || "#89b4fa";
                    Colors.rawSecondary = c.color5 || "#cba6f7";
                    Colors.rawTertiary = c.color4 || c.color2 || "#94e2d5";
                    Colors.rawError = themeDaemon.harmonizeRed(Colors.rawPrimary, themeDaemon.isDark);
                    Colors.rawWarning = c.color3 || "#f9e2af";
                    Colors.rawPeach = c.color11 || c.color3 || "#fab387";
                    Colors.rawGreen = c.color2 || "#a6e3a1";

                    themeDaemon.applyExternalThemes();
                } catch (e) {}
            }
        }
    }
}
