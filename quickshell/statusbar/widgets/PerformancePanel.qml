import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"

PanelWindow {
    id: perfPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12
    property var metricsModel: []
    readonly property bool cardHovered: cardHover.hovered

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
        enabled: perfPanel.isOpen
        onClicked: perfPanel.close()
    }

    // Floating System Monitor List Panel (directly below PerformanceWidget)
    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((perfPanel.width - width - 8), perfPanel.anchorX))
        width: 245
        height: listCol.implicitHeight + 20
        radius: 10
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: perfPanel.isOpen ? 1.0 : 0.0
        scale: perfPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        HoverHandler {
            id: cardHover
        }

        ColumnLayout {
            id: listCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Text {
                Layout.leftMargin: 4
                text: "System Monitor"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Repeater {
                model: perfPanel.metricsModel

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 6
                    color: rowMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        VectorIcon {
                            Layout.alignment: Qt.AlignVCenter
                            name: rowItem.modelData.icon
                            color: rowItem.modelData.color
                            size: 14
                        }

                        Text {
                            Layout.fillWidth: true
                            text: rowItem.modelData.label
                            color: "#e2e8f0"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                        }

                        Text {
                            text: rowItem.modelData.value
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }
}
