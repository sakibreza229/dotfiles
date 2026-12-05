pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: screenshotTool

    property string saveDir: "/home/sr/Pictures/Screenshots"
    property string videoSaveDir: "/home/sr/Videos"
    property bool overlayOpen: false
    property bool ocrOpen: false
    property string ocrText: ""
    property string initialMode: "shot"
    property string freezePath: "/tmp/qs_freeze.png"
    property int freezeSeq: 0
    property var windowRects: []
    property string lastCachePath: ""

    property bool isRecording: false
    property int elapsedSeconds: 0
    property int fps: 60
    property string _currentVideoFile: ""
    readonly property string formattedTime: {
        var mins = Math.floor(elapsedSeconds / 60);
        var secs = elapsedSeconds % 60;
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function openInMode(m) {
        initialMode = m || "shot";
        prepareTimer.restart();
    }

    function startRecording(targetMode, regionGeom) {
        if (isRecording) return;
        var dir = videoSaveDir;
        var script = "mkdir -p '" + dir + "' && ";
        if (targetMode !== "screen" && regionGeom && regionGeom.length > 0) {
            script +=
                "f='" + dir + "/recording-'$(date +%Y%m%d-%H%M%S)'.mp4'; " +
                "printf 'STARTED|%s\\n' \"$f\"; " +
                "exec gpu-screen-recorder -w region -region '" + regionGeom + "' -f " + fps + " -a default_output -fallback-cpu-encoding yes -o \"$f\" </dev/null >/dev/null 2>&1";
        } else {
            script +=
                "mon=$(hyprctl monitors -j 2>/dev/null | grep -m1 '\"name\"' | cut -d'\"' -f4); " +
                "[ -n \"$mon\" ] || mon='eDP-1'; " +
                "f='" + dir + "/recording-'$(date +%Y%m%d-%H%M%S)'.mp4'; " +
                "printf 'STARTED|%s\\n' \"$f\"; " +
                "exec gpu-screen-recorder -w \"$mon\" -f " + fps + " -a default_output -fallback-cpu-encoding yes -o \"$f\" </dev/null >/dev/null 2>&1";
        }
        recProc.running = false;
        recProc.command = ["sh", "-c", script];
        recProc.running = true;
    }

    function stopRecording() {
        if (!isRecording) return;
        Quickshell.execDetached(["killall", "-INT", "gpu-screen-recorder"]);
    }

    Timer {
        id: recElapsedTimer
        interval: 1000
        repeat: true
        running: screenshotTool.isRecording
        onTriggered: screenshotTool.elapsedSeconds += 1
    }

    Process {
        id: recProc
        running: false
        stdout: SplitParser {
            onRead: line => {
                var trimmed = line.trim();
                if (trimmed.startsWith("STARTED|")) {
                    screenshotTool._currentVideoFile = trimmed.substring(8);
                    screenshotTool.elapsedSeconds = 0;
                    screenshotTool.isRecording = true;
                    Quickshell.execDetached([
                        "notify-send", "-a", "Screen Recorder",
                        "Recording Started", "Recording 60 fps..."
                    ]);
                }
            }
        }
        onExited: {
            var wasRecording = screenshotTool.isRecording;
            var savedFile = screenshotTool._currentVideoFile;
            screenshotTool.isRecording = false;
            screenshotTool._currentVideoFile = "";
            if (wasRecording && savedFile.length > 0) {
                Quickshell.execDetached([
                    "notify-send", "-a", "Screen Recorder",
                    "Recording Saved", savedFile.split("/").pop()
                ]);
            }
        }
    }

    IpcHandler {
        target: "recorder"
        function toggle(): void {
            if (screenshotTool.isRecording) screenshotTool.stopRecording();
            else screenshotTool.openInMode("record");
        }
        function start(): void { screenshotTool.openInMode("record"); }
        function stop(): void { screenshotTool.stopRecording(); }
    }

    function copyText(txt) {
        if (!txt || txt.length === 0) return;
        var b64 = Qt.btoa(unescape(encodeURIComponent(txt)));
        Quickshell.execDetached(["sh", "-c", "printf '%s' '" + b64 + "' | base64 -d | wl-copy"]);
        ClipboardTool.addEntry({ type: "text", value: txt });
    }

    function exportText(txt, ext) {
        if (!txt || txt.length === 0) return;
        var b64 = Qt.btoa(unescape(encodeURIComponent(txt)));
        var safeExt = (ext === "md") ? "md" : "txt";
        var cmd =
            "mkdir -p \"$HOME/Documents\" && " +
            "out=\"$HOME/Documents/ocr-$(date +%Y%m%d-%H%M%S)." + safeExt + "\" && " +
            "printf '%s' '" + b64 + "' | base64 -d > \"$out\" && " +
            "notify-send -a 'Screenshot OCR' 'Text Exported' \"Saved $(basename \"$out\") to ~/Documents\"";
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function saveLastCapture() {
        if (!lastCachePath || lastCachePath.length === 0) return;
        var dir = saveDir;
        var cmd =
            "mkdir -p '" + dir + "' && " +
            "out='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && " +
            "cp -f '" + lastCachePath + "' \"$out\" && " +
            "notify-send -a 'Screenshot' -i \"$out\" 'Screenshot Saved' \"Saved $(basename \"$out\")\"";
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function captureRegion() {
        initialMode = "shot";
        prepareTimer.restart();
    }

    function captureFull() {
        fullTimer.restart();
    }

    function closeOverlay() {
        overlayOpen = false;
    }

    function buildCopyAndNotifyScript(srcExpr, cropArgs) {
        return "mkdir -p \"$HOME/.cache/quickshell/clip_images\" && " +
            "tmp='/tmp/qs_shot_out.png' && " +
            "magick " + srcExpr + " " + cropArgs + " \"$tmp\" && " +
            "wl-copy --type image/png < \"$tmp\" >/dev/null 2>&1 && " +
            "h=$(sha256sum \"$tmp\" | cut -d' ' -f1) && " +
            "cache=\"$HOME/.cache/quickshell/clip_images/$h.png\" && " +
            "cp -f \"$tmp\" \"$cache\" && " +
            "printf 'OK|%s|%s\\n' \"$cache\" \"$h\"";
    }

    function executeAnnotated(srcPath, x, y, w, h) {
        overlayOpen = false;
        var rx = Math.max(0, Math.round(x));
        var ry = Math.max(0, Math.round(y));
        var rw = Math.max(1, Math.round(w));
        var rh = Math.max(1, Math.round(h));
        var cropArgs = "-crop " + rw + "x" + rh + "+" + rx + "+" + ry + " +repage";
        actionProc.running = false;
        actionProc.command = ["sh", "-c", buildCopyAndNotifyScript("'" + srcPath + "'", cropArgs)];
        actionProc.running = true;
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
                "magick '" + src + "' -crop " + rw + "x" + rh + "+" + rx + "+" + ry + " +repage -resize 200% -colorspace Gray \"$tmp\" && " +
                "txt=$(tesseract \"$tmp\" stdout --psm 6 2>/dev/null | sed '/^[[:space:]]*$/d'); " +
                "if [ -n \"$txt\" ]; then " +
                "  printf '%s' \"$txt\" | wl-copy; " +
                "  b64=$(printf '%s' \"$txt\" | base64 -w0); " +
                "  printf 'TEXTB64|%s\\n' \"$b64\"; " +
                "else " +
                "  notify-send -a 'Screenshot OCR' 'No Text Found' 'No readable text in selected region'; " +
                "fi";
            actionProc.running = false;
            actionProc.command = ["sh", "-c", ocrCmd];
            actionProc.running = true;
            return;
        }

        var cropArgs = "-crop " + rw + "x" + rh + "+" + rx + "+" + ry + " +repage";
        actionProc.running = false;
        actionProc.command = ["sh", "-c", buildCopyAndNotifyScript("'" + src + "'", cropArgs)];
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
                    if (parts.length >= 3) {
                        screenshotTool.lastCachePath = parts[1];
                        ClipboardTool.addEntry({ type: "image", value: parts[1], hash: parts[2] });
                        Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-i", parts[1], "-A", "save=Save", "Screenshot Copied", "Copied to clipboard"]);
                    }
                } else if (trimmed.startsWith("COLOR|")) {
                    ClipboardTool.addEntry({ type: "text", value: trimmed.substring(6) });
                } else if (trimmed.startsWith("TEXTB64|")) {
                    try {
                        var decoded = decodeURIComponent(escape(Qt.atob(trimmed.substring(8))));
                        screenshotTool.ocrText = decoded;
                        screenshotTool.ocrOpen = true;
                        ClipboardTool.addEntry({ type: "text", value: decoded });
                    } catch (e) {}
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
            var script =
                "mkdir -p \"$HOME/.cache/quickshell/clip_images\" && " +
                "tmp='/tmp/qs_shot_out.png' && " +
                "grim \"$tmp\" && " +
                "wl-copy --type image/png < \"$tmp\" >/dev/null 2>&1 && " +
                "h=$(sha256sum \"$tmp\" | cut -d' ' -f1) && " +
                "cache=\"$HOME/.cache/quickshell/clip_images/$h.png\" && " +
                "cp -f \"$tmp\" \"$cache\" && " +
                "printf 'OK|%s|%s\\n' \"$cache\" \"$h\"";
            actionProc.running = false;
            actionProc.command = ["sh", "-c", script];
            actionProc.running = true;
        }
    }
}
