pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: daemon

    // ─── Configuration ─────────────────────────────────────────────────────
    property bool enabled: true
    property real spriteSize: 20.0
    property int fadeMs: 220
    property real spacing: 3.0
    property int maxParticles: 180
    property real trailOpacity: 0.7
    property color trailColor: "#000000"

    readonly property string _trackerSrc: Qt.resolvedUrl("cursor-tracker.c").toString().replace(/^file:\/\//, "")

    property real cursorX: -1
    property real cursorY: -1

    signal cursorSampled(real x, real y)

    function toggle() {
        enabled = !enabled;
        saveState();
    }

    function enable() {
        if (!enabled) {
            enabled = true;
            saveState();
        }
    }

    function disable() {
        if (enabled) {
            enabled = false;
            saveState();
        }
    }

    function updateConfig(patch) {
        if (patch.enabled !== undefined) enabled = !!patch.enabled;
        if (patch.spriteSize !== undefined) spriteSize = Math.max(8, Math.min(40, patch.spriteSize));
        if (patch.fadeMs !== undefined) fadeMs = Math.max(80, Math.min(600, patch.fadeMs));
        if (patch.spacing !== undefined) spacing = Math.max(2.0, Math.min(12.0, patch.spacing));
        if (patch.trailOpacity !== undefined) trailOpacity = Math.max(0.1, Math.min(1.0, Math.round(patch.trailOpacity * 100) / 100));
        if (patch.trailColor !== undefined) trailColor = patch.trailColor;
        saveState();
    }

    function resetConfig() {
        enabled = true;
        spriteSize = 20.0;
        fadeMs = 220;
        spacing = 3.0;
        trailOpacity = 0.7;
        trailColor = "#000000";
        saveState();
    }

    function saveState() {
        const b64 = Qt.btoa(unescape(encodeURIComponent(JSON.stringify({
            enabled: enabled,
            spriteSize: spriteSize,
            fadeMs: fadeMs,
            spacing: spacing,
            trailOpacity: trailOpacity,
            trailColor: trailColor.toString()
        }))));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' '" + b64 + "' | base64 -d > \"$HOME/.cache/quickshell/cursor_trail.json\""
        ]);
    }

    // Load persisted toggle/style settings on startup
    Process {
        id: loadStateProc
        command: ["sh", "-c", "cat \"$HOME/.cache/quickshell/cursor_trail.json\" 2>/dev/null || true"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                if (!raw) return;
                try {
                    const parsed = JSON.parse(raw);
                    if (typeof parsed.enabled === "boolean") daemon.enabled = parsed.enabled;
                    if (typeof parsed.spriteSize === "number" && parsed.spriteSize > 2) daemon.spriteSize = parsed.spriteSize;
                    if (typeof parsed.fadeMs === "number" && parsed.fadeMs >= 40) daemon.fadeMs = parsed.fadeMs;
                    if (typeof parsed.spacing === "number" && parsed.spacing >= 1) daemon.spacing = parsed.spacing;
                    if (typeof parsed.trailOpacity === "number") daemon.trailOpacity = Math.max(0.05, Math.min(1.0, parsed.trailOpacity));
                    if (typeof parsed.trailColor === "string" && parsed.trailColor.length > 0) daemon.trailColor = parsed.trailColor;
                } catch (e) {}
            }
        }
    }

    // Compile-if-needed & run native C tracker (1-2 MB RAM, ~0.1% CPU)
    Process {
        id: trackerProc
        command: [
            "sh", "-c",
            "bin=\"$HOME/.cache/quickshell/cursor-tracker\"; " +
            "src='" + daemon._trackerSrc.replace(/'/g, "'\\''") + "'; " +
            "mkdir -p \"$HOME/.cache/quickshell\"; " +
            "if [ ! -x \"$bin\" ] || [ \"$src\" -nt \"$bin\" ]; then " +
            "  gcc -O2 -Wall -Wextra \"$src\" -lm -o \"$bin\" || exit 1; " +
            "fi; " +
            "exec \"$bin\""
        ]
        running: daemon.enabled
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                if (!line) return;
                const comma = line.indexOf(",");
                if (comma === -1) return;
                const x = parseFloat(line.substring(0, comma));
                const y = parseFloat(line.substring(comma + 1));
                if (isNaN(x) || isNaN(y)) return;
                daemon.cursorX = x;
                daemon.cursorY = y;
                daemon.cursorSampled(x, y);
            }
        }
    }
}
