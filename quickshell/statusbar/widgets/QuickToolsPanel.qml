import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import "../../daemon/theme"
import "../../tools"

PanelWindow {
    id: quickToolsPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 120
    property var toolsModel: []
    property var pinnedIds: []
    property string menuToolId: ""
    property bool editMode: false

    readonly property var pinnedTools: {
        var out = [];
        for (var i = 0; i < pinnedIds.length; i++) {
            for (var j = 0; j < toolsModel.length; j++) {
                if (toolsModel[j].id === pinnedIds[i]) {
                    out.push(toolsModel[j]);
                    break;
                }
            }
        }
        return out;
    }

    readonly property var unpinnedTools: {
        var out = [];
        for (var i = 0; i < toolsModel.length; i++) {
            if (pinnedIds.indexOf(toolsModel[i].id) === -1) out.push(toolsModel[i]);
        }
        return out;
    }

    signal toolTriggered(string toolId)
    signal pinToggled(string toolId)
    signal moveRequested(string toolId, int delta)

    screen: screenRef
    visible: isOpen || dockWrap.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0

    function open() {
        menuToolId = "";
        editMode = false;
        isOpen = true;
    }

    function close() {
        menuToolId = "";
        editMode = false;
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    component ToolTile: Item {
        id: toolItem
        required property var toolData
        readonly property bool isPinned: quickToolsPanel.pinnedIds.indexOf(toolData.id) !== -1
        readonly property bool menuOpen: quickToolsPanel.menuToolId === toolData.id && !quickToolsPanel.editMode

        Layout.preferredWidth: 40
        Layout.preferredHeight: 40
        z: dragMouse.drag.active ? 30 : (menuOpen ? 20 : 1)

        // Hover tooltip pill above icon
        Rectangle {
            visible: opacity > 0.01 && !toolItem.menuOpen && !quickToolsPanel.editMode
            opacity: toolMouse.containsMouse ? 1.0 : 0.0
            anchors.bottom: toolBtn.top
            anchors.bottomMargin: 12
            anchors.horizontalCenter: toolBtn.horizontalCenter
            width: tipText.implicitWidth + 16
            height: 24
            radius: 8
            color: ThemeDaemon.bgElevated
            border.color: toolItem.toolData.color
            border.width: 1

            Behavior on opacity { NumberAnimation { duration: 120 } }

            Text {
                id: tipText
                anchors.centerIn: parent
                text: toolItem.toolData.name
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
                font.weight: Font.Medium
            }
        }

        // Right-click 3-option Action Menu (Open / Pin or Unpin / Edit Order)
        Rectangle {
            id: actionMenu
            visible: opacity > 0.01
            opacity: toolItem.menuOpen ? 1.0 : 0.0
            scale: toolItem.menuOpen ? 1.0 : 0.92
            anchors.bottom: toolBtn.top
            anchors.bottomMargin: 12
            anchors.horizontalCenter: toolBtn.horizontalCenter
            width: 118
            height: menuCol.implicitHeight + 10
            radius: 10
            color: ThemeDaemon.bgElevated
            border.color: toolItem.toolData.color
            border.width: 1
            z: 25

            Behavior on opacity { NumberAnimation { duration: 130 } }
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            ColumnLayout {
                id: menuCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 5
                }
                spacing: 3

                // Open
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    radius: 6
                    color: openOptMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: "Open"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: openOptMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var tid = toolItem.toolData.id;
                            quickToolsPanel.close();
                            quickToolsPanel.toolTriggered(tid);
                        }
                    }
                }

                // Pin / Unpin
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    radius: 6
                    color: pinOptMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: toolItem.isPinned ? "Unpin" : "Pin"
                        color: toolItem.isPinned ? ThemeDaemon.accentRed : ThemeDaemon.accent
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: pinOptMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            quickToolsPanel.menuToolId = "";
                            quickToolsPanel.pinToggled(toolItem.toolData.id);
                        }
                    }
                }

                // Edit Order
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    radius: 6
                    color: editOptMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: "Edit Order"
                        color: ThemeDaemon.accentSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: editOptMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            quickToolsPanel.menuToolId = "";
                            quickToolsPanel.editMode = true;
                        }
                    }
                }
            }
        }

        Rectangle {
            id: toolBtn
            width: 40
            height: 40
            x: 0
            y: 0
            radius: 12
            color: (toolMouse.containsMouse || toolItem.menuOpen || dragMouse.drag.active)
                ? toolItem.toolData.color
                : ThemeDaemon.bgPill
            border.color: quickToolsPanel.editMode ? toolItem.toolData.color : "transparent"
            border.width: quickToolsPanel.editMode ? 1 : 0
            scale: dragMouse.drag.active ? 1.14 : ((toolMouse.containsMouse || toolItem.menuOpen) ? 1.08 : 1.0)

            Behavior on color { ColorAnimation { duration: 130 } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

            VectorIcon {
                anchors.centerIn: parent
                name: toolItem.toolData.icon
                color: (toolMouse.containsMouse || toolItem.menuOpen || dragMouse.drag.active)
                    ? ThemeDaemon.bgBase
                    : toolItem.toolData.color
                size: 18

                Behavior on color { ColorAnimation { duration: 130 } }
            }

            // Normal mode: Left-click opens tool, Right-click opens menu
            MouseArea {
                id: toolMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !quickToolsPanel.editMode
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        quickToolsPanel.menuToolId = (quickToolsPanel.menuToolId === toolItem.toolData.id)
                            ? ""
                            : toolItem.toolData.id;
                    } else {
                        var tid = toolItem.toolData.id;
                        quickToolsPanel.close();
                        quickToolsPanel.toolTriggered(tid);
                    }
                }
            }

            // Edit mode: Drag & Drop to reorder horizontally
            MouseArea {
                id: dragMouse
                anchors.fill: parent
                enabled: quickToolsPanel.editMode
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: toolBtn
                drag.axis: Drag.XAxis

                property real startX: 0

                onPressed: mouse => {
                    startX = toolBtn.x;
                }

                onPositionChanged: {
                    if (!drag.active) return;
                    var dx = toolBtn.x - startX;
                    if (dx > 34) {
                        quickToolsPanel.moveRequested(toolItem.toolData.id, 1);
                        toolBtn.x = 0;
                        startX = 0;
                    } else if (dx < -34) {
                        quickToolsPanel.moveRequested(toolItem.toolData.id, -1);
                        toolBtn.x = 0;
                        startX = 0;
                    }
                }

                onReleased: {
                    toolBtn.x = 0;
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: quickToolsPanel.isOpen
        onClicked: {
            if (quickToolsPanel.menuToolId !== "") {
                quickToolsPanel.menuToolId = "";
            } else if (quickToolsPanel.editMode) {
                quickToolsPanel.editMode = false;
            } else {
                quickToolsPanel.close();
            }
        }
    }

    Item {
        id: dockWrap

        readonly property int earSize: 18
        readonly property int cornerRadius: 20
        readonly property int bodyWidth: iconsRow.implicitWidth + 28
        readonly property int bodyHeight: 62

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: bodyWidth + earSize * 2
        height: bodyHeight

        focus: quickToolsPanel.isOpen
        Keys.onEscapePressed: {
            if (quickToolsPanel.menuToolId !== "") quickToolsPanel.menuToolId = "";
            else if (quickToolsPanel.editMode) quickToolsPanel.editMode = false;
            else quickToolsPanel.close();
        }

        opacity: quickToolsPanel.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: quickToolsPanel.isOpen ? 0 : 72
            Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Subtle Edit Mode banner above dock
        Rectangle {
            visible: opacity > 0.01
            opacity: quickToolsPanel.editMode ? 1.0 : 0.0
            anchors.bottom: parent.top
            anchors.bottomMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            width: editHintTxt.implicitWidth + 20
            height: 24
            radius: 12
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.accentSecondary
            border.width: 1
            Behavior on opacity { NumberAnimation { duration: 140 } }

            Text {
                id: editHintTxt
                anchors.centerIn: parent
                text: "Drag icons to reorder • Click outside or Esc when done"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
            }
        }

        // Bottom concave-ear dock silhouette
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: ThemeDaemon.bgBase

                startX: 0; startY: dockWrap.bodyHeight
                PathQuad { x: dockWrap.earSize; y: dockWrap.bodyHeight - dockWrap.earSize; controlX: dockWrap.earSize; controlY: dockWrap.bodyHeight }
                PathLine { x: dockWrap.earSize; y: dockWrap.cornerRadius }
                PathQuad { x: dockWrap.earSize + dockWrap.cornerRadius; y: 0; controlX: dockWrap.earSize; controlY: 0 }
                PathLine { x: dockWrap.earSize + dockWrap.bodyWidth - dockWrap.cornerRadius; y: 0 }
                PathQuad { x: dockWrap.earSize + dockWrap.bodyWidth; y: dockWrap.cornerRadius; controlX: dockWrap.earSize + dockWrap.bodyWidth; controlY: 0 }
                PathLine { x: dockWrap.earSize + dockWrap.bodyWidth; y: dockWrap.bodyHeight - dockWrap.earSize }
                PathQuad { x: dockWrap.earSize * 2 + dockWrap.bodyWidth; y: dockWrap.bodyHeight; controlX: dockWrap.earSize + dockWrap.bodyWidth; controlY: dockWrap.bodyHeight }
                PathLine { x: 0; y: dockWrap.bodyHeight }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: quickToolsPanel.menuToolId = ""
        }

        RowLayout {
            id: iconsRow
            anchors.centerIn: parent
            spacing: 10

            // Add More Tool Button (Left)
            Item {
                id: addToolBtnWrap
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40

                Rectangle {
                    visible: opacity > 0.01 && !quickToolsPanel.editMode
                    opacity: addBtnMouse.containsMouse ? 1.0 : 0.0
                    anchors.bottom: addToolBtn.top
                    anchors.bottomMargin: 12
                    anchors.horizontalCenter: addToolBtn.horizontalCenter
                    width: addTipTxt.implicitWidth + 16
                    height: 24
                    radius: 8
                    color: ThemeDaemon.bgElevated
                    border.color: ThemeDaemon.accent
                    border.width: 1

                    Behavior on opacity { NumberAnimation { duration: 120 } }

                    Text {
                        id: addTipTxt
                        anchors.centerIn: parent
                        text: "Add Tool"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                Rectangle {
                    id: addToolBtn
                    anchors.centerIn: parent
                    width: 40
                    height: 40
                    radius: 12
                    color: addBtnMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: addBtnMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰐕"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        color: addBtnMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: addBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            quickToolsPanel.close();
                            AddTool.open();
                        }
                    }
                }
            }

            // Separator between Add Tool button and pinned tools
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 22
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                radius: 0.5
                color: ThemeDaemon.border
            }

            // Pinned Tools
            Repeater {
                model: quickToolsPanel.pinnedTools
                delegate: ToolTile {
                    required property var modelData
                    toolData: modelData
                }
            }

            // Separator between pinned and unpinned tools
            Rectangle {
                visible: quickToolsPanel.pinnedTools.length > 0 && quickToolsPanel.unpinnedTools.length > 0
                Layout.preferredWidth: 1
                Layout.preferredHeight: 22
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                radius: 0.5
                color: ThemeDaemon.border
            }

            // Unpinned Tools
            Repeater {
                model: quickToolsPanel.unpinnedTools
                delegate: ToolTile {
                    required property var modelData
                    toolData: modelData
                }
            }
        }
    }
}
