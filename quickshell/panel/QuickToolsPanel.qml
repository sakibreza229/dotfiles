import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import "../daemon/theme"
import "../tools"
import "../statusbar/widgets"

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
        readonly property bool expanded: (toolMouse.containsMouse || menuOpen) && !quickToolsPanel.editMode

        implicitWidth: toolBtn.width
        implicitHeight: 40
        Layout.preferredWidth: toolBtn.width
        Layout.preferredHeight: 40
        z: dragMouse.drag.active ? 30 : (menuOpen ? 20 : 1)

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
            width: toolItem.expanded ? (btnRow.implicitWidth + 22) : 38
            height: 38
            x: 0
            y: 1
            radius: 19
            clip: true
            color: (toolMouse.containsMouse || toolItem.menuOpen || dragMouse.drag.active)
                ? ThemeDaemon.accent
                : "transparent"
            border.color: quickToolsPanel.editMode ? ThemeDaemon.accentSecondary : "transparent"
            border.width: quickToolsPanel.editMode ? 1 : 0

            Behavior on width { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 130 } }

            Row {
                id: btnRow
                anchors.centerIn: parent
                spacing: 6

                VectorIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: toolItem.toolData.icon
                    color: (toolMouse.containsMouse || toolItem.menuOpen || dragMouse.drag.active)
                        ? ThemeDaemon.bgBase
                        : ThemeDaemon.textPrimary
                    size: 17

                    Behavior on color { ColorAnimation { duration: 130 } }
                }

                Text {
                    visible: toolItem.expanded
                    anchors.verticalCenter: parent.verticalCenter
                    text: toolItem.toolData.name
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: ThemeDaemon.bgBase
                }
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

    Row {
        id: dockWrap
        spacing: 8

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 48
        anchors.horizontalCenter: parent.horizontalCenter
        height: 54

        focus: quickToolsPanel.isOpen
        Keys.onEscapePressed: {
            if (quickToolsPanel.menuToolId !== "") quickToolsPanel.menuToolId = "";
            else if (quickToolsPanel.editMode) quickToolsPanel.editMode = false;
            else quickToolsPanel.close();
        }

        opacity: quickToolsPanel.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: quickToolsPanel.isOpen ? 0 : 40
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        // Main Floating Pill
        Rectangle {
            id: mainPill
            width: iconsRow.implicitWidth + 16
            height: 54
            radius: 27
            color: ThemeDaemon.bgElevated
            border.color: quickToolsPanel.editMode ? ThemeDaemon.accentSecondary : ThemeDaemon.borderSoft
            border.width: 1

            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            // Subtle Edit Mode banner above pill
            Rectangle {
                visible: opacity > 0.01
                opacity: quickToolsPanel.editMode ? 1.0 : 0.0
                anchors.bottom: parent.top
                anchors.bottomMargin: 10
                anchors.horizontalCenter: parent.horizontalCenter
                width: editHintTxt.implicitWidth + 22
                height: 26
                radius: 13
                color: ThemeDaemon.bgElevated
                border.color: ThemeDaemon.accentSecondary
                border.width: 1
                Behavior on opacity { NumberAnimation { duration: 140 } }

                Text {
                    id: editHintTxt
                    anchors.centerIn: parent
                    text: "Edit mode • Drag icons to reorder"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: quickToolsPanel.menuToolId = ""
            }

            RowLayout {
                id: iconsRow
                anchors.centerIn: parent
                spacing: 6

                // Pinned Tools Segmented Capsule (first)
                Rectangle {
                    visible: quickToolsPanel.pinnedTools.length > 0
                    Layout.preferredWidth: pinnedSegRow.implicitWidth + 6
                    Layout.preferredHeight: 40
                    radius: 20
                    color: ThemeDaemon.bgPill

                    Row {
                        id: pinnedSegRow
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: quickToolsPanel.pinnedTools
                            delegate: ToolTile {
                                required property var modelData
                                toolData: modelData
                            }
                        }
                    }
                }

                // Divider between pinned and unpinned tools
                Rectangle {
                    visible: quickToolsPanel.pinnedTools.length > 0 && quickToolsPanel.unpinnedTools.length > 0
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 20
                    Layout.leftMargin: 2
                    Layout.rightMargin: 2
                    radius: 0.5
                    color: ThemeDaemon.border
                }

                // Unpinned Tools (clean borderless icons)
                Repeater {
                    model: quickToolsPanel.unpinnedTools
                    delegate: ToolTile {
                        required property var modelData
                        toolData: modelData
                    }
                }

                // Divider before settings + close / done
                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 20
                    Layout.leftMargin: 2
                    Layout.rightMargin: 2
                    radius: 0.5
                    color: ThemeDaemon.border
                }

                // Settings button (expands inline on hover)
                Rectangle {
                    visible: !quickToolsPanel.editMode
                    Layout.preferredWidth: settingsMouse.containsMouse ? (settingsRow.implicitWidth + 20) : 36
                    Layout.preferredHeight: 36
                    radius: 18
                    clip: true
                    color: settingsMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                    Behavior on Layout.preferredWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Row {
                        id: settingsRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰒓"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            color: settingsMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                        }

                        Text {
                            visible: settingsMouse.containsMouse
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Settings"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: ThemeDaemon.textPrimary
                        }
                    }

                    MouseArea {
                        id: settingsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            quickToolsPanel.close();
                            Quickshell.execDetached(["quickshell", "ipc", "call", "settings", "open"]);
                        }
                    }
                }

                // Edit Mode Done capsule (or Close X button)
                Rectangle {
                    visible: quickToolsPanel.editMode
                    Layout.preferredWidth: doneRow.implicitWidth + 20
                    Layout.preferredHeight: 36
                    radius: 18
                    color: doneMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.1) : ThemeDaemon.accent

                    Behavior on color { ColorAnimation { duration: 100 } }

                    Row {
                        id: doneRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "✓"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: ThemeDaemon.bgBase
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Done"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: ThemeDaemon.bgBase
                        }
                    }

                    MouseArea {
                        id: doneMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: quickToolsPanel.editMode = false
                    }
                }

                Rectangle {
                    visible: !quickToolsPanel.editMode
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: closePillMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        color: closePillMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: closePillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: quickToolsPanel.close()
                    }
                }
            }
        }

        // Detached Far-Right Squircle Action Button (Edit Mode / Quick Tools)
        Rectangle {
            id: editSquircle
            width: 52
            height: 52
            radius: 16
            anchors.verticalCenter: mainPill.verticalCenter
            color: quickToolsPanel.editMode
                ? ThemeDaemon.accent
                : (editSquircleMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgElevated)
            border.color: (quickToolsPanel.editMode || editSquircleMouse.containsMouse)
                ? ThemeDaemon.accent
                : ThemeDaemon.borderSoft
            border.width: 1

            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on border.color { ColorAnimation { duration: 120 } }

            Text {
                anchors.centerIn: parent
                text: "󰏫"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 19
                color: quickToolsPanel.editMode
                    ? ThemeDaemon.bgBase
                    : (editSquircleMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textPrimary)
            }

            MouseArea {
                id: editSquircleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    quickToolsPanel.menuToolId = "";
                    quickToolsPanel.editMode = !quickToolsPanel.editMode;
                }
            }
        }
    }
}
