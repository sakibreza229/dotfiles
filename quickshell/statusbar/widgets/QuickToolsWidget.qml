import QtQuick
import Quickshell
import "../../tools"
import "../../daemon/theme"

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
            ScreenRecorderTool.toggle();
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
                onClicked: quickToolsPanel.toggle()
            }
        }

        // Up to 2 pinned tool icons
        Repeater {
            model: quickToolsWidget.pinnedTools

            Rectangle {
                id: pinnedBtn
                required property var modelData

                width: 20
                height: 20
                radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: btnMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: pinnedBtn.modelData.icon
                    color: pinnedBtn.modelData.color
                    size: 14
                }

                MouseArea {
                    id: btnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: quickToolsWidget.runTool(pinnedBtn.modelData.id)
                }
            }
        }
    }
}
