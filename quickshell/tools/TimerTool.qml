pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../daemon/theme"

Scope {
    id: timerTool

    property bool isOpen: false

    function open() {
        isOpen = true
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        isOpen = !isOpen
    }

    IpcHandler {
        target: "timer"
        function toggle(): void { timerTool.toggle() }
        function open(): void { timerTool.open() }
        function close(): void { timerTool.close() }
    }

    PanelWindow {
        id: panel

        visible: timerTool.isOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: timerTool.isOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: timerTool.isOpen
            onClicked: timerTool.close()
        }

        Rectangle {
            id: panelBg
            anchors.centerIn: parent
            width: 300
            height: contentCol.implicitHeight + 32
            radius: 16
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.border
            border.width: 1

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
                        text: "Timer"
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
                            onClicked: timerTool.close()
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

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "󰔟"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 26
                            color: ThemeDaemon.accentGreen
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
                            text: "Timer & Pomodoro app coming soon."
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
