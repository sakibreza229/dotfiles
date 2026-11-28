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
        var b64 = Qt.btoa(unescape(encodeURIComponent(json)));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p ~/.cache/quickshell && printf '%s' '" + b64 + "' | base64 -d > ~/.cache/quickshell/clipboard_history.json"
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
            var mime = item.value.endsWith(".jpg") ? "image/jpeg" : "image/png";
            Quickshell.execDetached([
                "sh", "-c",
                "[ -f '" + escaped + "' ] && wl-copy --type " + mime + " < '" + escaped + "'"
            ]);
        } else {
            var b64 = Qt.btoa(unescape(encodeURIComponent(item.value)));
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
            }
        }
    }

    // Read current clipboard (supports images & text)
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
            "else " +
            "  b64=$(wl-paste --no-newline 2>/dev/null | base64 -w0); " +
            "  [ -n \"$b64\" ] && printf 'TXT|%s\\n' \"$b64\"; " +
            "fi"
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var out = text.trim();
                if (out.startsWith("IMG|")) {
                    var parts = out.split("|");
                    if (parts.length >= 3) {
                        clipboardTool.addEntry({ type: "image", value: parts[1], hash: parts[2] });
                    }
                } else if (out.startsWith("TXT|")) {
                    var b64 = out.substring(4);
                    try {
                        var decoded = decodeURIComponent(escape(Qt.atob(b64)));
                        if (decoded.length > 0) {
                            clipboardTool.addEntry({ type: "text", value: decoded });
                        }
                    } catch(e) {}
                }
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
                }
            }
        }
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
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: 6
            anchors.leftMargin: Math.max(8, Math.min((panelWindow.width - width - 8), clipboardTool.anchorX))
            width: 340
            height: 400
            radius: 10
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.border
            border.width: 1

            opacity: clipboardTool.isOpen ? 1.0 : 0.0
            scale: clipboardTool.isOpen ? 1.0 : 0.96
            transformOrigin: Item.TopLeft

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
                        color: "#ffffff"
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
                                color: "#ffffff"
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
                                text: clipItem.isImage
                                    ? clipboardTool.imageLabel(clipItem.modelData)
                                    : (clipItem.modelData.value || "").replace(/\s+/g, " ").trim()
                                color: clipItem.isSelected ? ThemeDaemon.accentTertiary : "#ffffff"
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
