import QtQuick
import QtQuick.Layouts
import Quickshell
import "../daemon/system"
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: powerProfilePanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12
    property string activeProfile: "balanced"
    readonly property bool cardHovered: cardHover.hovered

    signal profileSelected(string profileId)

    readonly property var profiles: [
        { id: "performance", name: "Performance", icon: "flame",   color: ThemeDaemon.accentRed },
        { id: "balanced",    name: "Balanced",    icon: "balance", color: ThemeDaemon.accent },
        { id: "power-saver", name: "Power Saver", icon: "leaf",    color: ThemeDaemon.accentGreen }
    ]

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
        enabled: powerProfilePanel.isOpen
        onClicked: powerProfilePanel.close()
    }

    // Floating Power Profile List Panel (below battery indicator)
    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((powerProfilePanel.width - width - 8), powerProfilePanel.anchorX - width))
        width: 210
        height: listCol.implicitHeight + 20
        radius: 10
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: powerProfilePanel.isOpen ? 1.0 : 0.0
        scale: powerProfilePanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopRight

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
                text: "Power Profile"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Repeater {
                model: powerProfilePanel.profiles

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    readonly property bool isActive: powerProfilePanel.activeProfile === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 6
                    color: rowItem.isActive
                        ? ThemeDaemon.bgHover
                        : (rowMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)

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
                            text: rowItem.modelData.name
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        Rectangle {
                            visible: rowItem.isActive
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: rowItem.modelData.color
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            powerProfilePanel.profileSelected(rowItem.modelData.id);
                            powerProfilePanel.close();
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: ThemeDaemon.border
            }

            // Battery Charging & Health Footer
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 6

                Rectangle {
                    visible: BatteryDaemon.status !== "Charging"
                    width: 6
                    height: 6
                    radius: 3
                    color: BatteryDaemon.status === "Full" ? ThemeDaemon.accentGreen : ThemeDaemon.textSecondary
                }

                VectorIcon {
                    visible: BatteryDaemon.status === "Charging"
                    name: "bolt"
                    color: ThemeDaemon.accentGreen
                    size: 12
                }

                Text {
                    text: BatteryDaemon.status
                    color: BatteryDaemon.status === "Charging" ? ThemeDaemon.accentGreen : ThemeDaemon.textBody
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "Health " + BatteryDaemon.health + "%"
                    color: BatteryDaemon.health >= 80
                        ? ThemeDaemon.accentGreen
                        : (BatteryDaemon.health >= 60 ? ThemeDaemon.accentYellow : ThemeDaemon.accentRed)
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }

            // Estimated Time Remaining / To Full
            RowLayout {
                visible: BatteryDaemon.timeStr.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 6

                Text {
                    text: BatteryDaemon.status === "Charging" ? "󰂄" : "󰅐"
                    color: BatteryDaemon.status === "Charging" ? ThemeDaemon.accentGreen : ThemeDaemon.textSecondary
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }

                Text {
                    text: "Est. " + BatteryDaemon.timeStr
                    color: ThemeDaemon.textSecondary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    Layout.fillWidth: true
                }
            }
        }
    }
}
