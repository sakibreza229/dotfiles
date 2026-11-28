import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"

PanelWindow {
    id: quickToolsPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12
    property var toolsModel: []
    property var pinnedIds: ["clipboard", "emoji"]
    readonly property bool cardHovered: cardHover.hovered

    signal toolTriggered(string toolId)
    signal pinToggled(string toolId)

    readonly property var pinnedTools: {
        var list = [];
        for (var i = 0; i < pinnedIds.length; i++) {
            for (var j = 0; j < toolsModel.length; j++) {
                if (toolsModel[j].id === pinnedIds[i]) {
                    list.push(toolsModel[j]);
                    break;
                }
            }
        }
        return list;
    }

    readonly property var unpinnedTools: {
        var list = [];
        for (var i = 0; i < toolsModel.length; i++) {
            if (pinnedIds.indexOf(toolsModel[i].id) === -1) {
                list.push(toolsModel[i]);
            }
        }
        return list;
    }

    screen: screenRef
    visible: isOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: false
    exclusiveZone: 0

    function open() {
        isOpen = true;
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    // Click outside panel to close
    MouseArea {
        anchors.fill: parent
        enabled: quickToolsPanel.isOpen
        onClicked: quickToolsPanel.close()
    }

    // Floating Quick Tools Grid Panel (anchored directly below QuickToolsWidget)
    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((quickToolsPanel.width - width - 8), quickToolsPanel.anchorX))
        width: 340
        height: Math.min(360, gridCol.implicitHeight + 20)
        radius: 10
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: quickToolsPanel.isOpen ? 1.0 : 0.0
        scale: quickToolsPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        HoverHandler {
            id: cardHover
        }

        ColumnLayout {
            id: gridCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4

                Text {
                    text: "Quick Tools"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: quickToolsPanel.pinnedTools.length + "/2 pinned"
                    color: "#e2e8f0"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                }
            }

            // Pinned Tools (4-column grid alignment)
            Grid {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 4
                rowSpacing: 4
                visible: quickToolsPanel.pinnedTools.length > 0

                Repeater {
                    model: quickToolsPanel.pinnedTools

                    delegate: Rectangle {
                        id: pinnedCell
                        required property var modelData

                        width: Math.floor((gridCol.width - 12) / 4)
                        height: 60
                        radius: 8
                        color: pinnedMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                        Behavior on color { ColorAnimation { duration: 100 } }

                        // Pin dot indicator
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 5
                            anchors.rightMargin: 5
                            width: 5
                            height: 5
                            radius: 2.5
                            color: ThemeDaemon.accent
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            spacing: 4

                            VectorIcon {
                                Layout.alignment: Qt.AlignHCenter
                                name: pinnedCell.modelData.icon
                                color: pinnedCell.modelData.color
                                size: 16
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: pinnedCell.modelData.name
                                color: ThemeDaemon.textPrimary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: pinnedMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    quickToolsPanel.pinToggled(pinnedCell.modelData.id);
                                } else {
                                    quickToolsPanel.toolTriggered(pinnedCell.modelData.id);
                                    quickToolsPanel.close();
                                }
                            }
                        }
                    }
                }
            }

            // Horizontal separator between pinned and unpinned tools
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: ThemeDaemon.border
                visible: quickToolsPanel.pinnedTools.length > 0 && quickToolsPanel.unpinnedTools.length > 0
            }

            // Unpinned Tools (4-column GridView)
            GridView {
                id: unpinnedGrid
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(200, Math.ceil(quickToolsPanel.unpinnedTools.length / 4) * 64)
                clip: true
                cellWidth: Math.floor(width / 4)
                cellHeight: 64
                model: quickToolsPanel.unpinnedTools

                delegate: Item {
                    id: unpinnedCell
                    required property var modelData

                    width: unpinnedGrid.cellWidth
                    height: unpinnedGrid.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: 8
                        color: unpinnedMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                        Behavior on color { ColorAnimation { duration: 100 } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            spacing: 4

                            VectorIcon {
                                Layout.alignment: Qt.AlignHCenter
                                name: unpinnedCell.modelData.icon
                                color: unpinnedCell.modelData.color
                                size: 16
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: unpinnedCell.modelData.name
                                color: ThemeDaemon.textPrimary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: unpinnedMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    quickToolsPanel.pinToggled(unpinnedCell.modelData.id);
                                } else {
                                    quickToolsPanel.toolTriggered(unpinnedCell.modelData.id);
                                    quickToolsPanel.close();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
