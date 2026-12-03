pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: screenshotTool

    property string saveDir: "/home/sr/Pictures/Screenshots"
    property bool overlayOpen: false
    property string freezePath: "/tmp/qs_freeze.png"
    property int freezeSeq: 0
    property var windowRects: []

    function captureRegion() {
        prepareTimer.restart();
    }

    function captureFull() {
        fullTimer.restart();
    }

    function closeOverlay() {
        overlayOpen = false;
    }

    function executeAction(action, x, y, w, h) {
        overlayOpen = false;
        var rx = Math.max(0, Math.round(x));
        var ry = Math.max(0, Math.round(y));
        var rw = Math.max(1, Math.round(w));
        var rh = Math.max(1, Math.round(h));
        var dir = saveDir;
        var src = freezePath;

        if (action === "color") {
            var colorCmd =
                "hex=$(magick '" + src + "' -crop 1x1+" + rx + "+" + ry + " +repage -depth 8 -format '#%[hex:u.p{0,0}]' info: 2>/dev/null | head -c 7); " +
                "[ -n \"$hex\" ] || exit 0; " +
                "printf '%s' \"$hex\" | wl-copy; " +
                "notify-send -a 'Color Picker' 'Color Copied' \"$hex\"; " +
                "printf 'COLOR|%s\\n' \"$hex\"";
            actionProc.running = false;
            actionProc.command = ["sh", "-c", colorCmd];
            actionProc.running = true;
            return;
        }

        if (action === "text") {
            var ocrCmd =
                "tmp='/tmp/qs_ocr.png'; " +
                "magick '" + src + "' -crop " + rw + "x" + rh + "+" + rx + "+" + ry + " +repage \"$tmp\" && " +
                "txt=$(tesseract \"$tmp\" stdout --psm 6 2>/dev/null | sed '/^[[:space:]]*$/d'); " +
                "if [ -n \"$txt\" ]; then " +
                "  printf '%s' \"$txt\" | wl-copy; " +
                "  notify-send -a 'Screenshot OCR' 'Text Copied' \"$(printf '%s' \"$txt\" | head -c 120)\"; " +
                "  printf 'TEXT|%s\\n' \"$(printf '%s' \"$txt\" | tr '\\n' ' ')\"; " +
                "else " +
                "  notify-send -a 'Screenshot OCR' 'No Text Found' 'No readable text in selected region'; " +
                "fi";
            actionProc.running = false;
            actionProc.command = ["sh", "-c", ocrCmd];
            actionProc.running = true;
            return;
        }

        var cropCmd =
            "mkdir -p '" + dir + "' \"$HOME/.cache/quickshell/clip_images\" && " +
            "f='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && " +
            "magick '" + src + "' -crop " + rw + "x" + rh + "+" + rx + "+" + ry + " +repage \"$f\" && " +
            "wl-copy --type image/png < \"$f\" >/dev/null 2>&1 && " +
            "h=$(sha256sum \"$f\" | cut -d' ' -f1) && " +
            "cache=\"$HOME/.cache/quickshell/clip_images/$h.png\" && " +
            "cp -f \"$f\" \"$cache\" && ";

        if (action === "edit") {
            cropCmd +=
                "if command -v satty >/dev/null 2>&1; then satty -f \"$f\" & " +
                "elif command -v swappy >/dev/null 2>&1; then swappy -f \"$f\" & " +
                "else xdg-open \"$f\" >/dev/null 2>&1 & fi && ";
        }

        cropCmd +=
            "notify-send -a 'Screenshot' -i \"$f\" 'Screenshot Captured' \"Saved & copied $(basename \"$f\")\" && " +
            "printf 'OK|%s|%s|%s\\n' \"$f\" \"$cache\" \"$h\"";

        actionProc.running = false;
        actionProc.command = ["sh", "-c", cropCmd];
        actionProc.running = true;
    }

    Process {
        id: prepareProc
        running: false
        command: [
            "sh", "-c",
            "grim '" + screenshotTool.freezePath + "' && " +
            "ws=$(hyprctl activeworkspace -j | python3 -c 'import sys,json; print(json.load(sys.stdin).get(\"id\",1))' 2>/dev/null || echo 1); " +
            "hyprctl clients -j | python3 -c 'import sys,json; ws=int(sys.argv[1]); cs=json.load(sys.stdin); print(json.dumps([{\"x\":c[\"at\"][0],\"y\":c[\"at\"][1],\"w\":c[\"size\"][0],\"h\":c[\"size\"][1],\"title\":c.get(\"title\",\"\")} for c in cs if c.get(\"mapped\") and not c.get(\"hidden\") and c.get(\"workspace\",{}).get(\"id\")==ws]))' \"$ws\" 2>/dev/null || echo '[]'"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    if (Array.isArray(parsed)) screenshotTool.windowRects = parsed;
                } catch (e) {
                    screenshotTool.windowRects = [];
                }
                screenshotTool.freezeSeq += 1;
                screenshotTool.overlayOpen = true;
            }
        }
    }

    Process {
        id: actionProc
        running: false
        stdout: SplitParser {
            onRead: line => {
                var trimmed = line.trim();
                if (trimmed.startsWith("OK|")) {
                    var parts = trimmed.split("|");
                    if (parts.length >= 4) {
                        ClipboardTool.addEntry({ type: "image", value: parts[2], hash: parts[3] });
                    }
                } else if (trimmed.startsWith("COLOR|")) {
                    ClipboardTool.addEntry({ type: "text", value: trimmed.substring(6) });
                } else if (trimmed.startsWith("TEXT|")) {
                    ClipboardTool.addEntry({ type: "text", value: trimmed.substring(5) });
                }
            }
        }
    }

    Timer {
        id: prepareTimer
        interval: 160
        repeat: false
        onTriggered: {
            if (!prepareProc.running) prepareProc.running = true;
        }
    }

    Timer {
        id: fullTimer
        interval: 180
        repeat: false
        onTriggered: {
            var dir = screenshotTool.saveDir;
            var script =
                "mkdir -p '" + dir + "' \"$HOME/.cache/quickshell/clip_images\" && " +
                "f='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && " +
                "grim \"$f\" && " +
                "wl-copy --type image/png < \"$f\" >/dev/null 2>&1 && " +
                "h=$(sha256sum \"$f\" | cut -d' ' -f1) && " +
                "cache=\"$HOME/.cache/quickshell/clip_images/$h.png\" && " +
                "cp -f \"$f\" \"$cache\" && " +
                "notify-send -a 'Screenshot' -i \"$f\" 'Screenshot Captured' \"Saved & copied $(basename \"$f\")\" && " +
                "printf 'OK|%s|%s|%s\\n' \"$f\" \"$cache\" \"$h\"";
            actionProc.running = false;
            actionProc.command = ["sh", "-c", script];
            actionProc.running = true;
        }
    }
}
