import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"

Rectangle {
    id: dashboardBtn

    property bool isOpen: false

    width: 28
    height: 28
    radius: 6
    color: (dashMouse.containsMouse || isOpen) ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "user"
        color: dashboardBtn.isOpen ? ThemeDaemon.accent : ThemeDaemon.textSecondary
        size: 16
    }

    MouseArea {
        id: dashMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: dashboardBtn.isOpen = !dashboardBtn.isOpen
    }

    PanelWindow {
        id: dashPanel

        visible: dashboardBtn.isOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: dashboardBtn.isOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: dashboardBtn.isOpen
            onClicked: dashboardBtn.isOpen = false
        }

        Rectangle {
            anchors.centerIn: parent
            width: 300
            height: contentCol.implicitHeight + 32
            radius: 16
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.border
            border.width: 1

            Keys.onEscapePressed: dashboardBtn.isOpen = false

            MouseArea {
                anchors.fill: parent
                z: -1
            }

            ColumnLayout {
                id: contentCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 16
                }
                spacing: 12

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Dashboard"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: ThemeDaemon.textPrimary
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        width: 20
                        height: 20
                        radius: 5
                        color: closeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: ThemeDaemon.textSecondary
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: dashboardBtn.isOpen = false
                        }
                    }
                }

                // Under Development Card
                Rectangle {
                    Layout.fillWidth: true
                    height: msgCol.implicitHeight + 28
                    radius: 10
                    color: ThemeDaemon.bgPill

                    ColumnLayout {
                        id: msgCol
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 6

                        VectorIcon {
                            Layout.alignment: Qt.AlignHCenter
                            name: "user"
                            color: ThemeDaemon.accent
                            size: 26
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Under Development"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: ThemeDaemon.textPrimary
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: "Personal dashboard coming soon."
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: ThemeDaemon.textMuted
                        }
                    }
                }
            }
        }
    }
}
