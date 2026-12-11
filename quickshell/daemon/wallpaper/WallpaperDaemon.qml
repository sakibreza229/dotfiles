pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: wallpaperDaemon

    property var wallpapers: []
    property var palettes: ({})
    property string currentWallpaper: ""
    property string picturesDir: "/home/sr/Pictures/Wallpapers"
    property string transitionMode: "random"
    readonly property var transitionModes: ["random", "grow", "outer"]
    property var _scanBuffer: []
    readonly property string _themeScript: "/home/sr/Projects/dotfiles/theme/apply.py"

    function cycleTransitionMode() {
        var idx = transitionModes.indexOf(transitionMode);
        transitionMode = transitionModes[(idx + 1) % transitionModes.length];
    }

    function refreshWallpapers() {
        if (!scanProc.running) {
            _scanBuffer = [];
            scanProc.running = true;
        }
    }

    function applyWallpaper(path) {
        if (!path || path.length === 0) return;
        currentWallpaper = path;

        var escaped = path.replace(/'/g, "'\\''");
        var cmd = "mkdir -p ~/.cache/quickshell && printf '%s' '" + escaped + "' > ~/.cache/quickshell/current_wallpaper; " +
            "if command -v swww >/dev/null 2>&1 && pgrep -x swww-daemon >/dev/null 2>&1; then " +
            "  swww img '" + escaped + "' --transition-type grow --transition-pos center --transition-duration 1.2 --transition-fps 60; " +
            "elif command -v swaybg >/dev/null 2>&1; then " +
            "  pkill -x swaybg || true; swaybg -i '" + escaped + "' -m fill & " +
            "fi";
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    Process {
        id: loadSavedProc
        command: ["sh", "-c", "cat ~/.cache/quickshell/current_wallpaper 2>/dev/null || true"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var p = data.trim();
                if (p.length > 0) {
                    wallpaperDaemon.currentWallpaper = p;
                }
            }
        }
    }

    Process {
        id: scanProc
        command: [
            "sh", "-c",
            "find '" + wallpaperDaemon.picturesDir + "' -maxdepth 3 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort"
        ]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                var p = line.trim();
                if (p.length > 0) {
                    wallpaperDaemon._scanBuffer.push(p);
                }
            }
        }
        onExited: {
            wallpaperDaemon.wallpapers = wallpaperDaemon._scanBuffer.slice();
            if (!paletteScanProc.running) {
                paletteScanProc.running = true;
            }
        }
    }

    Process {
        id: paletteScanProc
        command: ["python3", wallpaperDaemon._themeScript, "--preview-dir", wallpaperDaemon.picturesDir]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                if (!raw) return;
                try {
                    const parsed = JSON.parse(raw);
                    if (parsed && typeof parsed === "object") {
                        wallpaperDaemon.palettes = parsed;
                    }
                } catch (e) {}
            }
        }
    }
}
