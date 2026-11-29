pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: screenshotTool

    property string saveDir: "/home/sr/Pictures/Screenshots"

    function captureRegion() {
        delayTimer.mode = "region";
        delayTimer.restart();
    }

    function captureFull() {
        delayTimer.mode = "full";
        delayTimer.restart();
    }

    Process {
        id: captureProc
        running: false

        stdout: SplitParser {
            onRead: line => {
                var trimmed = line.trim();
                if (!trimmed.startsWith("OK|")) return;
                var parts = trimmed.split("|");
                if (parts.length < 4) return;
                var savedPath = parts[1];
                var cachePath = parts[2];
                var hash = parts[3];
                ClipboardTool.addEntry({ type: "image", value: cachePath, hash: hash });
            }
        }
    }

    // Small delay lets QuickToolsPanel fade out before slurp/grim captures the screen
    Timer {
        id: delayTimer
        property string mode: "region"
        interval: 180
        repeat: false
        onTriggered: {
            var dir = screenshotTool.saveDir;
            var script = "";
            if (mode === "full") {
                script =
                    "mkdir -p '" + dir + "' \"$HOME/.cache/quickshell/clip_images\" && " +
                    "f='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && " +
                    "grim \"$f\"";
            } else {
                script =
                    "mkdir -p '" + dir + "' \"$HOME/.cache/quickshell/clip_images\" && " +
                    "area=$(slurp </dev/null) || exit 0; [ -n \"$area\" ] || exit 0; " +
                    "f='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && " +
                    "grim -g \"$area\" \"$f\"";
            }
            script +=
                " && wl-copy --type image/png < \"$f\" >/dev/null 2>&1" +
                " && h=$(sha256sum \"$f\" | cut -d' ' -f1)" +
                " && cache=\"$HOME/.cache/quickshell/clip_images/$h.png\"" +
                " && cp -f \"$f\" \"$cache\"" +
                " && notify-send -a 'Screenshot' -i \"$f\" 'Screenshot Captured' \"Saved & copied $(basename \"$f\")\"" +
                " && printf 'OK|%s|%s|%s\\n' \"$f\" \"$cache\" \"$h\"";

            captureProc.running = false;
            captureProc.command = ["sh", "-c", script];
            captureProc.running = true;
        }
    }
}
