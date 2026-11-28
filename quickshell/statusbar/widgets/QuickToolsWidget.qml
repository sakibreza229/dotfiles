import QtQuick
import Quickshell
import "../../tools"
import "../../daemon/theme"

Rectangle {
    id: quickToolsWidget

    property var screenRef: null
    property real panelAnchorX: 12

    readonly property var toolsCatalog: [
        { id: "clipboard",   name: "Clipboard Manager", icon: "clipboard",   color: ThemeDaemon.accentTertiary },
        { id: "emoji",       name: "Emoji Picker",      icon: "emoji",       color: ThemeDaemon.accentYellow },
        { id: "colorpicker", name: "Color Picker",      icon: "colorpicker", color: ThemeDaemon.accentSecondary },
        { id: "screenshot",  name: "Screenshot",        icon: "screenshot",  color: ThemeDaemon.accent },
        { id: "record",      name: "Screen Recorder",   icon: "record",      color: ThemeDaemon.accentRed },
        { id: "ocr",         name: "Text Extractor",    icon: "ocr",         color: ThemeDaemon.accentGreen },
        { id: "qr",          name: "QR Scanner",        icon: "qr",          color: ThemeDaemon.accentPeach },
        { id: "calculator",  name: "Calculator",        icon: "calculator",  color: "#74c7ec" },
        { id: "timer",       name: "Timer",             icon: "clock",       color: "#f5c2e7" }
    ]

    property var pinnedIds: ["clipboard", "emoji"]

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
        } else if (toolId === "screenshot") {
            ScreenshotTool.captureRegion();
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
    }

    readonly property bool anyHovered: moreHover.hovered || quickToolsPanel.cardHovered

    onAnyHoveredChanged: {
        if (anyHovered) {
            closeTimer.stop();
            quickToolsPanel.open();
        } else {
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (!quickToolsWidget.anyHovered) {
                quickToolsPanel.close();
            }
        }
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

        // More Tools Indicator (Grid-Plus, opens QuickToolsPanel on hover)
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (moreHover.hovered || quickToolsPanel.isOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            HoverHandler {
                id: moreHover
            }

            VectorIcon {
                anchors.centerIn: parent
                name: "grid-plus"
                color: quickToolsPanel.isOpen ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                size: 13
            }
        }
    }
}
