pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../daemon/theme"

Scope {
    id: clipboardTool

    property var history: []
    property int maxItems: 30
    property bool isOpen: false
    property string searchQuery: ""
    property int selectedIndex: 0

    property bool _pendingRead: false
    readonly property string _b64Alphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

    function utf8ToB64(str) {
        if (!str) return "";
        var encoded = encodeURIComponent(str);
        var bytes = [];
        for (var i = 0; i < encoded.length; i++) {
            var ch = encoded.charAt(i);
            if (ch === "%") {
                bytes.push(parseInt(encoded.substr(i + 1, 2), 16));
                i += 2;
            } else {
                bytes.push(ch.charCodeAt(0));
            }
        }
        var out = "";
        var alpha = _b64Alphabet;
        for (var j = 0; j < bytes.length; j += 3) {
            var b0 = bytes[j];
            var hasB1 = (j + 1) < bytes.length;
            var hasB2 = (j + 2) < bytes.length;
            var b1 = hasB1 ? bytes[j + 1] : 0;
            var b2 = hasB2 ? bytes[j + 2] : 0;
            var triplet = (b0 << 16) | (b1 << 8) | b2;
            out += alpha.charAt((triplet >> 18) & 0x3f);
            out += alpha.charAt((triplet >> 12) & 0x3f);
            out += hasB1 ? alpha.charAt((triplet >> 6) & 0x3f) : "=";
            out += hasB2 ? alpha.charAt(triplet & 0x3f) : "=";
        }
        return out;
    }

    function b64ToUtf8(b64) {
        if (!b64) return "";
        var clean = b64.replace(/[^A-Za-z0-9+/=]/g, "");
        var alpha = _b64Alphabet;
        var bytes = [];
        for (var i = 0; i < clean.length; i += 4) {
            var c0 = alpha.indexOf(clean.charAt(i));
            var c1 = alpha.indexOf(clean.charAt(i + 1));
            var ch2 = clean.charAt(i + 2);
            var ch3 = clean.charAt(i + 3);
            var c2 = (ch2 === "=" || ch2 === "") ? -1 : alpha.indexOf(ch2);
            var c3 = (ch3 === "=" || ch3 === "") ? -1 : alpha.indexOf(ch3);
            if (c0 < 0 || c1 < 0) break;
            var triplet = (c0 << 18) | (c1 << 12) | ((c2 >= 0 ? c2 : 0) << 6) | (c3 >= 0 ? c3 : 0);
            bytes.push((triplet >> 16) & 0xff);
            if (c2 >= 0) bytes.push((triplet >> 8) & 0xff);
            if (c3 >= 0) bytes.push(triplet & 0xff);
        }
        var pct = "";
        var raw = "";
        for (var j = 0; j < bytes.length; j++) {
            var b = bytes[j];
            pct += "%" + (b < 16 ? "0" : "") + b.toString(16);
            raw += String.fromCharCode(b);
        }
        try {
            return decodeURIComponent(pct);
        } catch (e) {
            return raw;
        }
    }

    function normalizeUriList(raw) {
        if (!raw) return "";
        var lines = raw.split(/\r?\n/);
        var paths = [];
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line.length === 0 || line.charAt(0) === "#") continue;
            if (line.indexOf("file://") === 0) {
                var pathPart = line.substring(7);
                try {
                    paths.push(decodeURIComponent(pathPart));
                } catch (e) {
                    paths.push(pathPart);
                }
            } else {
                paths.push(line);
            }
        }
        return paths.join("\n");
    }

    function imageFileUrl(item) {
        if (!item || !item.value) return "";
        if (item.type === "image") return "file://" + item.value;
        var trimmed = item.value.trim();
        if (trimmed.indexOf("\n") !== -1) return "";
        if (/^(file:\/\/|\/).+\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(trimmed)) {
            return trimmed.indexOf("file://") === 0 ? trimmed : ("file://" + trimmed);
        }
        return "";
    }

    function imageLabel(item) {
        if (!item || !item.value) return "Image";
        if (item.type === "image") return "Image";
        var parts = item.value.trim().split("/");
        var name = parts[parts.length - 1] || "Image";
        try {
            return decodeURIComponent(name);
        } catch (e) {
            return name;
        }
    }

    readonly property var filteredHistory: {
        var q = searchQuery.trim().toLowerCase();
        if (q.length === 0) return history;
        var out = [];
        for (var i = 0; i < history.length; i++) {
            var item = history[i];
            if (imageFileUrl(item) !== "") {
                if ("image".indexOf(q) !== -1 || (item.value || "").toLowerCase().indexOf(q) !== -1) {
                    out.push(item);
                }
            } else if ((item.value || "").toLowerCase().indexOf(q) !== -1) {
                out.push(item);
            }
        }
        return out;
    }

    function open() {
        searchQuery = "";
        searchInput.text = "";
        selectedIndex = 0;
        isOpen = true;
        searchInput.forceActiveFocus();
    }

    function close() {
        isOpen = false;
    }

    function toggle(xPos) {
        if (xPos !== undefined) anchorX = xPos;
        if (isOpen) close();
        else open();
    }

    property real anchorX: 12

    function saveHistory() {
        var json = JSON.stringify(history);
        var b64 = utf8ToB64(json);
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p ~/.cache/quickshell && tmp=$(mktemp ~/.cache/quickshell/clipboard_history.json.XXXXXX) && printf '%s' '" + b64 + "' | base64 -d > \"$tmp\" && mv -f \"$tmp\" ~/.cache/quickshell/clipboard_history.json"
        ]);
    }

    function itemKey(item) {
        return item.type + ":" + (item.hash || item.value);
    }

    function addEntry(item) {
        if (!item || !item.value) return;
        if (item.type === "text" && item.value.trim().length === 0) return;

        var key = itemKey(item);
        if (history.length > 0 && itemKey(history[0]) === key) return;

        var next = [item];
        for (var i = 0; i < history.length && next.length < maxItems; i++) {
            if (itemKey(history[i]) !== key) {
                next.push(history[i]);
            }
        }
        history = next;
        saveHistory();
    }

    function copyEntry(item) {
        if (!item) return;
        if (item.type === "image") {
            var escaped = item.value.replace(/'/g, "'\\''");
            var mime = item.value.endsWith(".jpg") ? "image/jpeg" : (item.value.endsWith(".webp") ? "image/webp" : "image/png");
            Quickshell.execDetached([
                "sh", "-c",
                "[ -f '" + escaped + "' ] && wl-copy --type " + mime + " < '" + escaped + "'"
            ]);
        } else {
            var b64 = utf8ToB64(item.value);
            Quickshell.execDetached([
                "sh", "-c",
                "printf '%s' '" + b64 + "' | base64 -d | wl-copy"
            ]);
        }
        addEntry(item);
        close();
    }

    function removeEntry(item) {
        var key = itemKey(item);
        var next = [];
        for (var i = 0; i < history.length; i++) {
            if (itemKey(history[i]) !== key) next.push(history[i]);
        }
        history = next;
        saveHistory();
        if (item.type === "image" && item.value) {
            var escaped = item.value.replace(/'/g, "'\\''");
            Quickshell.execDetached(["rm", "-f", escaped]);
        }
    }

    function clearAll() {
        history = [];
        saveHistory();
        Quickshell.execDetached(["sh", "-c", "rm -rf ~/.cache/quickshell/clip_images"]);
    }

    // Load persisted clipboard history on startup
    Process {
        id: loadProc
        command: ["sh", "-c", "cat ~/.cache/quickshell/clipboard_history.json 2>/dev/null || echo '[]'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    if (Array.isArray(parsed)) {
                        var normalized = [];
                        for (var i = 0; i < parsed.length; i++) {
                            var entry = parsed[i];
                            if (typeof entry === "string") {
                                normalized.push({ type: "text", value: entry });
                            } else if (entry && entry.type && entry.value) {
                                normalized.push(entry);
                            }
                        }
                        clipboardTool.history = normalized;
                    }
                } catch(e) {}
                if (!readClipProc.running) {
                    readClipProc.running = true;
                }
            }
        }
    }

    // Read current clipboard (supports images, text, and file URIs)
    Process {
        id: readClipProc
        command: [
            "sh", "-c",
            "types=$(wl-paste --list-types 2>/dev/null) || exit 0; " +
            "if echo \"$types\" | grep -qE '^image/(png|jpeg|webp)$'; then " +
            "  mime=$(echo \"$types\" | grep -E '^image/(png|jpeg|webp)$' | head -n1); " +
            "  ext=${mime#image/}; [ \"$ext\" = 'jpeg' ] && ext='jpg'; " +
            "  dir=\"$HOME/.cache/quickshell/clip_images\"; mkdir -p \"$dir\"; " +
            "  tmp=$(mktemp); " +
            "  if wl-paste --type \"$mime\" > \"$tmp\" 2>/dev/null && [ -s \"$tmp\" ]; then " +
            "    h=$(sha256sum \"$tmp\" | cut -d' ' -f1); " +
            "    dest=\"$dir/$h.$ext\"; " +
            "    [ -f \"$dest\" ] && rm -f \"$tmp\" || mv \"$tmp\" \"$dest\"; " +
            "    printf 'IMG|%s|%s\\n' \"$dest\" \"$h\"; " +
            "  else " +
            "    rm -f \"$tmp\"; " +
            "  fi; " +
            "elif echo \"$types\" | grep -qE '^(text/plain(;charset=utf-8)?|UTF8_STRING|TEXT|STRING)$'; then " +
            "  b64=$(wl-paste --no-newline 2>/dev/null | base64 -w0); " +
            "  [ -n \"$b64\" ] && printf 'TXT|%s\\n' \"$b64\"; " +
            "elif echo \"$types\" | grep -qE '^text/uri-list$'; then " +
            "  b64=$(wl-paste --type text/uri-list --no-newline 2>/dev/null | base64 -w0); " +
            "  [ -n \"$b64\" ] && printf 'URI|%s\\n' \"$b64\"; " +
            "else " +
            "  b64=$(wl-paste --no-newline 2>/dev/null | base64 -w0); " +
            "  [ -n \"$b64\" ] && printf 'TXT|%s\\n' \"$b64\"; " +
            "fi"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var out = text.trim();
                if (out.startsWith("IMG|")) {
                    var parts = out.split("|");
                    if (parts.length >= 3) {
                        clipboardTool.addEntry({ type: "image", value: parts[1], hash: parts[2] });
                    }
                } else if (out.startsWith("TXT|") || out.startsWith("URI|")) {
                    var isUri = out.startsWith("URI|");
                    var b64 = out.substring(4);
                    var decoded = clipboardTool.b64ToUtf8(b64);
                    if (isUri) {
                        decoded = clipboardTool.normalizeUriList(decoded);
                    }
                    if (decoded.length > 0) {
                        clipboardTool.addEntry({ type: "text", value: decoded });
                    }
                }
            }
        }
        onExited: {
            if (clipboardTool._pendingRead) {
                clipboardTool._pendingRead = false;
                readClipProc.running = true;
            }
        }
    }

    Timer {
        id: watcherRestartTimer
        interval: 500
        repeat: false
        onTriggered: {
            if (!clipWatcher.running) {
                clipWatcher.running = true;
            }
        }
    }

    // Event-driven Wayland clipboard watcher
    Process {
        id: clipWatcher
        command: ["wl-paste", "--watch", "echo", "changed"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (!readClipProc.running) {
                    readClipProc.running = true;
                } else {
                    clipboardTool._pendingRead = true;
                }
            }
        }
        onExited: watcherRestartTimer.restart()
    }

    PanelWindow {
        id: panelWindow

        visible: clipboardTool.isOpen || card.opacity > 0.01
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: clipboardTool.isOpen
        exclusiveZone: 0

        // Click outside to close
        MouseArea {
            anchors.fill: parent
            enabled: clipboardTool.isOpen
            onClicked: clipboardTool.close()
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 440
            height: 460
            radius: 12
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.borderOuter
            border.width: 1

            opacity: clipboardTool.isOpen ? 1.0 : 0.0
            scale: clipboardTool.isOpen ? 1.0 : 0.96
            transformOrigin: Item.Center

            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Clipboard History"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        Layout.preferredHeight: 20
                        Layout.preferredWidth: countTxt.implicitWidth + 12
                        radius: 5
                        color: ThemeDaemon.bgPill

                        Text {
                            id: countTxt
                            anchors.centerIn: parent
                            text: clipboardTool.filteredHistory.length + " items"
                            color: ThemeDaemon.accentTertiary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: clipboardTool.history.length > 0
                        Layout.preferredHeight: 24
                        Layout.preferredWidth: clearTxt.implicitWidth + 14
                        radius: 6
                        color: clearMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            id: clearTxt
                            anchors.centerIn: parent
                            text: "Clear"
                            color: ThemeDaemon.accentRed
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: clipboardTool.clearAll()
                        }
                    }
                }

                // Search Bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 8
                    color: ThemeDaemon.bgPill

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Canvas {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            antialiasing: true
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.reset();
                                ctx.strokeStyle = ThemeDaemon.accentTertiary;
                                ctx.lineWidth = 1.6;
                                ctx.lineCap = "round";
                                ctx.beginPath();
                                ctx.arc(6.0, 6.0, 4.2, 0, Math.PI * 2);
                                ctx.stroke();
                                ctx.beginPath();
                                ctx.moveTo(9.2, 9.2);
                                ctx.lineTo(12.5, 12.5);
                                ctx.stroke();
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search clipboard..."
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                visible: searchInput.text.length === 0
                            }

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: ThemeDaemon.textPrimary
                                selectionColor: ThemeDaemon.accentTertiary
                                selectedTextColor: "#11111b"
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                focus: clipboardTool.isOpen

                                onTextChanged: {
                                    clipboardTool.searchQuery = text;
                                    clipboardTool.selectedIndex = 0;
                                    clipList.positionViewAtBeginning();
                                }

                                Keys.onEscapePressed: clipboardTool.close()
                                Keys.onUpPressed: {
                                    if (clipboardTool.filteredHistory.length > 0) {
                                        clipboardTool.selectedIndex = Math.max(0, clipboardTool.selectedIndex - 1);
                                        clipList.positionViewAtIndex(clipboardTool.selectedIndex, ListView.Contain);
                                    }
                                }
                                Keys.onDownPressed: {
                                    if (clipboardTool.filteredHistory.length > 0) {
                                        clipboardTool.selectedIndex = Math.min(clipboardTool.filteredHistory.length - 1, clipboardTool.selectedIndex + 1);
                                        clipList.positionViewAtIndex(clipboardTool.selectedIndex, ListView.Contain);
                                    }
                                }
                                Keys.onReturnPressed: {
                                    if (clipboardTool.filteredHistory.length > 0) {
                                        clipboardTool.copyEntry(clipboardTool.filteredHistory[clipboardTool.selectedIndex]);
                                    }
                                }
                                Keys.onEnterPressed: {
                                    if (clipboardTool.filteredHistory.length > 0) {
                                        clipboardTool.copyEntry(clipboardTool.filteredHistory[clipboardTool.selectedIndex]);
                                    }
                                }
                            }
                        }
                    }
                }

                // History List (Text + Image previews)
                ListView {
                    id: clipList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: clipboardTool.filteredHistory

                    delegate: Rectangle {
                        id: clipItem
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === clipboardTool.selectedIndex
                        readonly property string thumbSource: clipboardTool.imageFileUrl(modelData)
                        readonly property bool isImage: thumbSource !== ""

                        width: clipList.width
                        height: isImage ? 64 : 42
                        radius: 8
                        color: isSelected
                            ? ThemeDaemon.bgHover
                            : (itemMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)

                        Behavior on color { ColorAnimation { duration: 100 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 10

                            // Image thumbnail preview
                            Rectangle {
                                visible: clipItem.isImage
                                Layout.preferredWidth: 76
                                Layout.preferredHeight: 48
                                radius: 6
                                color: "#181825"
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: clipItem.thumbSource
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize: Qt.size(160, 100)
                                }
                            }

                            // Image label or Text preview
                            Text {
                                Layout.fillWidth: true
                                text: clipItem.modelData.type === "image"
                                    ? clipboardTool.imageLabel(clipItem.modelData)
                                    : (clipItem.modelData.value || "").replace(/\s+/g, " ").trim()
                                color: clipItem.isSelected ? ThemeDaemon.accentTertiary : ThemeDaemon.textPrimary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Rectangle {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                radius: 4
                                color: delMouse.containsMouse ? "#40f38ba8" : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "✕"
                                    color: delMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textSecondary
                                    font.pixelSize: 10
                                }

                                MouseArea {
                                    id: delMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: clipboardTool.removeEntry(clipItem.modelData)
                                }
                            }
                        }

                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            z: -1
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: clipboardTool.selectedIndex = clipItem.index
                            onClicked: clipboardTool.copyEntry(clipItem.modelData)
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: clipboardTool.filteredHistory.length === 0
                        text: clipboardTool.history.length === 0 ? "Clipboard is empty" : "No matching entries"
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
