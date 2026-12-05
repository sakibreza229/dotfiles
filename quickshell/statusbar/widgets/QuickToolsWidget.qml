import QtQuick
import Quickshell
import Quickshell.Io
import "../../tools"
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: quickToolsWidget

    property var screenRef: null
    property real panelAnchorX: 12

    property var toolsCatalog: [
        { id: "clipboard",   name: "Clipboard Manager", icon: "clipboard",   color: ThemeDaemon.accentTertiary },
        { id: "emoji",       name: "Emoji Picker",      icon: "emoji",       color: ThemeDaemon.accentYellow },
        { id: "colorpicker", name: "Color Picker",      icon: "colorpicker", color: ThemeDaemon.accentSecondary },
        { id: "screenshot",  name: "Screenshot",        icon: "screenshot",  color: ThemeDaemon.accent },
        { id: "record",      name: "Screen Recorder",   icon: "record",      color: ThemeDaemon.accentRed },
        { id: "timer",       name: "Timer",             icon: "clock",       color: ThemeDaemon.accentGreen }
    ]

    property var pinnedIds: ["clipboard", "screenshot"]

    function saveState() {
        var order = [];
        for (var i = 0; i < toolsCatalog.length; i++) {
            order.push(toolsCatalog[i].id);
        }
        var payload = JSON.stringify({ pinnedIds: pinnedIds, order: order });
        var b64 = Qt.btoa(unescape(encodeURIComponent(payload)));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' '" + b64 + "' | base64 -d > \"$HOME/.cache/quickshell/quicktools.json\""
        ]);
    }

    function applyLoadedState(data) {
        if (!data || typeof data !== "object") return;

        // Reorder toolsCatalog while preserving ThemeDaemon color bindings and any new tools
        if (Array.isArray(data.order) && data.order.length > 0) {
            var byId = {};
            for (var i = 0; i < toolsCatalog.length; i++) {
                byId[toolsCatalog[i].id] = toolsCatalog[i];
            }
            var reordered = [];
            var seen = {};
            for (var j = 0; j < data.order.length; j++) {
                var id = data.order[j];
                if (byId[id] && !seen[id]) {
                    reordered.push(byId[id]);
                    seen[id] = true;
                }
            }
            for (var k = 0; k < toolsCatalog.length; k++) {
                var tid = toolsCatalog[k].id;
                if (!seen[tid]) reordered.push(toolsCatalog[k]);
            }
            toolsCatalog = reordered;
        }

        if (Array.isArray(data.pinnedIds)) {
            var validIds = {};
            for (var m = 0; m < toolsCatalog.length; m++) {
                validIds[toolsCatalog[m].id] = true;
            }
            var nextPins = [];
            for (var n = 0; n < data.pinnedIds.length && nextPins.length < 2; n++) {
                var pid = data.pinnedIds[n];
                if (validIds[pid] && nextPins.indexOf(pid) === -1) {
                    nextPins.push(pid);
                }
            }
            pinnedIds = nextPins;
        }
    }

    Process {
        id: loadStateProc
        command: ["sh", "-c", "cat \"$HOME/.cache/quickshell/quicktools.json\" 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    quickToolsWidget.applyLoadedState(parsed);
                } catch (e) {}
            }
        }
    }

    function moveTool(toolId, delta) {
        var pIdx = pinnedIds.indexOf(toolId);
        if (pIdx !== -1) {
            var targetP = pIdx + delta;
            if (targetP >= 0 && targetP < pinnedIds.length) {
                var nextP = pinnedIds.slice();
                var tmpP = nextP[pIdx];
                nextP[pIdx] = nextP[targetP];
                nextP[targetP] = tmpP;
                pinnedIds = nextP;
                saveState();
            }
            return;
        }

        // Reorder among unpinned items in toolsCatalog
        var unpinnedIndices = [];
        for (var i = 0; i < toolsCatalog.length; i++) {
            if (pinnedIds.indexOf(toolsCatalog[i].id) === -1) {
                unpinnedIndices.push(i);
            }
        }
        var curCatIdx = -1;
        for (var j = 0; j < unpinnedIndices.length; j++) {
            if (toolsCatalog[unpinnedIndices[j]].id === toolId) {
                curCatIdx = j;
                break;
            }
        }
        var targetU = curCatIdx + delta;
        if (curCatIdx !== -1 && targetU >= 0 && targetU < unpinnedIndices.length) {
            var a = unpinnedIndices[curCatIdx];
            var b = unpinnedIndices[targetU];
            var nextC = toolsCatalog.slice();
            var tmpC = nextC[a];
            nextC[a] = nextC[b];
            nextC[b] = tmpC;
            toolsCatalog = nextC;
            saveState();
        }
    }

    function togglePinnedTool(toolId) {
        var next = pinnedIds.slice();
        var idx = next.indexOf(toolId);
        if (idx !== -1) {
            next.splice(idx, 1);
        } else {
            if (next.length >= 2) {
                next.shift();
            }
            next.push(toolId);
        }
        pinnedIds = next;
        saveState();
    }

    function runTool(toolId) {
        if (toolId === "clipboard") {
            ClipboardTool.toggle(quickToolsWidget.panelAnchorX);
        } else if (toolId === "emoji") {
            EmojiTool.toggle();
        } else if (toolId === "screenshot") {
            ScreenshotTool.captureRegion();
        } else if (toolId === "colorpicker") {
            ColorPickerTool.toggle();
        } else if (toolId === "record") {
            if (ScreenshotTool.isRecording) ScreenshotTool.stopRecording();
            else ScreenshotTool.openInMode("record");
        } else if (toolId === "timer") {
            TimerTool.toggle();
        }
    }

    readonly property var pinnedTools: {
        var list = [];
        for (var i = 0; i < pinnedIds.length && list.length < 2; i++) {
            var id = pinnedIds[i];
            for (var j = 0; j < toolsCatalog.length; j++) {
                if (toolsCatalog[j].id === id) {
                    list.push(toolsCatalog[j]);
                    break;
                }
            }
        }
        return list;
    }

    property var pinnedAppIds: ["kitty", "firefox", "code-oss", "org.kde.dolphin", "spotify"]

    function saveAppsState() {
        var payload = JSON.stringify({ pinnedAppIds: pinnedAppIds });
        var b64 = Qt.btoa(unescape(encodeURIComponent(payload)));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' '" + b64 + "' | base64 -d > \"$HOME/.cache/quickshell/quickapps.json\""
        ]);
    }

    function togglePinnedApp(appId) {
        if (!appId) return;
        var next = pinnedAppIds.slice();
        var idx = next.indexOf(appId);
        if (idx !== -1) next.splice(idx, 1);
        else next.push(appId);
        pinnedAppIds = next;
        saveAppsState();
    }

    Process {
        id: loadAppsProc
        command: ["sh", "-c", "cat \"$HOME/.cache/quickshell/quickapps.json\" 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    if (parsed && Array.isArray(parsed.pinnedAppIds)) {
                        quickToolsWidget.pinnedAppIds = parsed.pinnedAppIds;
                    }
                } catch (e) {}
            }
        }
    }

    AllAppsPanel {
        id: allAppsPanel
        screenRef: quickToolsWidget.screenRef
        pinnedIds: quickToolsWidget.pinnedAppIds
        onPinToggled: appId => quickToolsWidget.togglePinnedApp(appId)
    }

    QuickAppsPanel {
        id: quickAppsPanel
        screenRef: quickToolsWidget.screenRef
        pinnedIds: quickToolsWidget.pinnedAppIds
        onAllAppsRequested: allAppsPanel.open()
        onPinToggled: appId => quickToolsWidget.togglePinnedApp(appId)
    }

    QuickToolsPanel {
        id: quickToolsPanel
        screenRef: quickToolsWidget.screenRef
        anchorX: quickToolsWidget.panelAnchorX
        toolsModel: quickToolsWidget.toolsCatalog
        pinnedIds: quickToolsWidget.pinnedIds
        onToolTriggered: toolId => quickToolsWidget.runTool(toolId)
        onPinToggled: toolId => quickToolsWidget.togglePinnedTool(toolId)
        onMoveRequested: (toolId, delta) => quickToolsWidget.moveTool(toolId, delta)
    }

    height: 28
    width: toolsRow.implicitWidth + 10
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    Row {
        id: toolsRow
        anchors.centerIn: parent
        spacing: 6

        // Quick Apps Button (toggles centered QuickAppsPanel)
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (appsMouse.containsMouse || quickAppsPanel.isOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: "󰀻"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                color: quickAppsPanel.isOpen ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                Behavior on color { ColorAnimation { duration: 100 } }
            }

            MouseArea {
                id: appsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (quickToolsPanel.isOpen) quickToolsPanel.close();
                    quickAppsPanel.toggle();
                }
            }
        }

        // More Tools Button (Grid-Plus, toggles centered QuickToolsPanel)
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (moreMouse.containsMouse || quickToolsPanel.isOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: "grid-plus"
                color: quickToolsPanel.isOpen ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                size: 13
            }

            MouseArea {
                id: moreMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (quickAppsPanel.isOpen) quickAppsPanel.close();
                    quickToolsPanel.toggle();
                }
            }
        }
    }
}
