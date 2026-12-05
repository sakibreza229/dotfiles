pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../wallpaper"

Scope {
    id: themeDaemon

    // ─── Shared UI State ───────────────────────────────────────────────────
    property bool notificationPanelOpen: false
    property int notificationPanelWidth: 388
    property bool powerPanelOpen: false
    property int powerPanelWidth: 84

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
            name: "Default (Dynamic)",
            bg: Colors.rawBg, surface: Colors.rawSurface, surfaceHigh: Colors.rawSurfaceHigh,
            onSurface: Colors.rawOnSurface, onSurfaceVar: Colors.rawOnSurfaceVar, outline: Colors.rawOutline,
            primary: Colors.rawPrimary, secondary: Colors.rawSecondary, tertiary: Colors.rawTertiary,
            error: Colors.rawError, warning: Colors.rawWarning, peach: Colors.rawPeach, green: Colors.rawGreen
        },
        {
            id: "cyber-green",
            name: "Cyber Green",
            bg: "#0a110d", surface: "#101b14", surfaceHigh: "#192b20",
            onSurface: "#7dffb3", onSurfaceVar: "#3fd682", outline: "#2d6b47",
            primary: "#00ff88", secondary: "#39d98a", tertiary: "#7ef5b4",
            error: "#ff4d6d", warning: "#00ff88", peach: "#39d98a", green: "#00ff88"
        },
        {
            id: "cyber-teal",
            name: "Cyber Teal",
            bg: "#091214", surface: "#0e1c20", surfaceHigh: "#162c32",
            onSurface: "#6ef7e8", onSurfaceVar: "#32bfa8", outline: "#296966",
            primary: "#00e5ff", secondary: "#2dd4bf", tertiary: "#67e8f9",
            error: "#ff5370", warning: "#00e5ff", peach: "#2dd4bf", green: "#34d399"
        },
        {
            id: "crystal-purple",
            name: "Crystal Purple",
            bg: "#100c18", surface: "#171224", surfaceHigh: "#241c38",
            onSurface: "#f2ebff", onSurfaceVar: "#c4b0e8", outline: "#574578",
            primary: "#c084fc", secondary: "#a855f7", tertiary: "#e879f9",
            error: "#fb7185", warning: "#fcd34d", peach: "#f4a261", green: "#6ee7b7"
        },
        {
            id: "cyber-red",
            name: "Cyber Red",
            bg: "#14090b", surface: "#1e0e11", surfaceHigh: "#2f151b",
            onSurface: "#ffebef", onSurfaceVar: "#e0a6b2", outline: "#6e3640",
            primary: "#ff2a55", secondary: "#ff5c7c", tertiary: "#ff8fa3",
            error: "#ff1e42", warning: "#ffb703", peach: "#ff7b54", green: "#4ade80"
        },
        {
            id: "pokkie-pink",
            name: "Pokkie Pink",
            bg: "#170e15", surface: "#221520", surfaceHigh: "#342031",
            onSurface: "#ffedf7", onSurfaceVar: "#e3b3cf", outline: "#704260",
            primary: "#ff70b8", secondary: "#f472b6", tertiary: "#fbcfe8",
            error: "#ff4d6d", warning: "#fde047", peach: "#fda4af", green: "#86efac"
        },
        {
            id: "solar-amber",
            name: "Solar Amber",
            bg: "#141008", surface: "#1f180c", surfaceHigh: "#302614",
            onSurface: "#fff6e0", onSurfaceVar: "#dbc48f", outline: "#6e5a34",
            primary: "#ffb000", secondary: "#f59e0b", tertiary: "#fcd34d",
            error: "#ef4444", warning: "#fbbf24", peach: "#fb923c", green: "#84cc16"
        },
        {
            id: "noir-mono",
            name: "Monochrome (B&W)",
            bg: "#0a0a0a", surface: "#141414", surfaceHigh: "#222222",
            onSurface: "#f5f5f5", onSurfaceVar: "#a3a3a3", outline: "#525252",
            primary: "#ffffff", secondary: "#d4d4d4", tertiary: "#a3a3a3",
            error: "#d4d4d4", warning: "#e5e5e5", peach: "#bdbdbd", green: "#fafafa"
        }
    ]

    function savePreset(presetId) {
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p ~/.cache/quickshell && printf '%s' '" + presetId + "' > ~/.cache/quickshell/theme_preset"
        ]);
    }

    readonly property string themeScript: "/home/sr/Projects/dotfiles/theme/apply.py"

    function applyPaletteJson(text) {
        try {
            var p = JSON.parse(text.trim());
            if (!p || !p.bg) return;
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
        } catch (e) {}
    }

    function runThemeSync(presetId, wallpaperPath) {
        var cmd = ["python3", themeScript, "--preset", presetId];
        if (wallpaperPath && wallpaperPath.length > 0) {
            cmd.push("--wallpaper", wallpaperPath);
        }
        if (!isDark) {
            cmd.push("--light");
        }
        applyThemeProc.command = cmd;
        applyThemeProc.running = false;
        applyThemeProc.running = true;
    }

    function applyPreset(presetId) {
        activePreset = presetId;
        savePreset(presetId);

        if (presetId === "wallpaper") {
            _lastWallpaper = "";
            if (WallpaperDaemon.currentWallpaper && WallpaperDaemon.currentWallpaper.length > 0) {
                updateFromWallpaper(WallpaperDaemon.currentWallpaper, true);
            } else {
                runThemeSync("wallpaper", "");
            }
            return;
        }

        runThemeSync(presetId, "");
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
                } else {
                    themeDaemon.runThemeSync("wallpaper", "");
                }
            }
        }
    }

    Connections {
        target: WallpaperDaemon
        function onCurrentWallpaperChanged() {
            if (themeDaemon.activePreset === "wallpaper") {
                themeDaemon.updateFromWallpaper(WallpaperDaemon.currentWallpaper, false);
            }
        }
    }

    property string _pendingWallpaper: ""

    Timer {
        id: wallpaperThemeDelay
        interval: 1050
        repeat: false
        onTriggered: {
            if (themeDaemon._pendingWallpaper.length > 0) {
                themeDaemon.runThemeSync("wallpaper", themeDaemon._pendingWallpaper);
            }
        }
    }

    function updateFromWallpaper(path, force) {
        if (!path || path.length === 0) return;
        if (!force && path === _lastWallpaper) return;
        _lastWallpaper = path;
        _pendingWallpaper = path;
        if (force) {
            wallpaperThemeDelay.stop();
            runThemeSync("wallpaper", path);
        } else {
            // Let the 1000ms wallpaper shader animation finish smoothly before running wal
            wallpaperThemeDelay.restart();
        }
    }

    Process {
        id: applyThemeProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: themeDaemon.applyPaletteJson(text)
        }
    }
}
