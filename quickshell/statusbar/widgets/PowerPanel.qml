import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"

PanelWindow {
    id: powerPanel

    property bool isOpen: false

    readonly property var actions: [
        { id: "lock",      label: "Lock",      icon: "lock",      color: ThemeDaemon.accentYellow, cmd: ["sh", "-c", "command -v hyprlock >/dev/null 2>&1 && hyprlock || loginctl lock-session"] },
        { id: "logout",    label: "Logout",    icon: "logout",    color: ThemeDaemon.accentGreen, cmd: ["hyprctl", "dispatch", "exit"] },
        { id: "sleep",     label: "Sleep",     icon: "moon",      color: ThemeDaemon.accent, cmd: ["systemctl", "suspend"] },
        { id: "hibernate", label: "Hibernate", icon: "hibernate", color: ThemeDaemon.accentSecondary, cmd: ["systemctl", "hibernate"] },
        { id: "restart",   label: "Restart",   icon: "restart",   color: ThemeDaemon.accentPeach, cmd: ["systemctl", "reboot"] },
        { id: "shutdown",  label: "Shutdown",  icon: "power",     color: ThemeDaemon.accentRed, cmd: ["systemctl", "poweroff"] }
    ]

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

    visible: isOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0

    MouseArea {
        anchors.fill: parent
        enabled: powerPanel.isOpen
        onClicked: powerPanel.close()
    }

    Rectangle {
        id: card
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: contentGrid.implicitWidth + 20
        height: contentGrid.implicitHeight + 20
        radius: 12
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        focus: powerPanel.isOpen
        Keys.onEscapePressed: powerPanel.close()

        opacity: powerPanel.isOpen ? 1.0 : 0.0

        transform: Translate {
            x: powerPanel.isOpen ? 0 : 40
            Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }

        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        GridLayout {
            id: contentGrid
            anchors.centerIn: parent
            columns: 1
            rowSpacing: 8

            Repeater {
                model: powerPanel.actions

                delegate: Rectangle {
                    id: actionBtn
                    required property var modelData

                    Layout.preferredWidth: 82
                    Layout.preferredHeight: 74
                    radius: 10
                    color: btnMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: btnMouse.containsMouse ? modelData.color : ThemeDaemon.borderSoft
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        VectorIcon {
                            Layout.alignment: Qt.AlignHCenter
                            name: actionBtn.modelData.icon
                            color: actionBtn.modelData.color
                            size: btnMouse.containsMouse ? 26 : 24

                            Behavior on size { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: actionBtn.modelData.label
                            color: btnMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium

                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }

                    MouseArea {
                        id: btnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var cmd = actionBtn.modelData.cmd;
                            powerPanel.close();
                            Quickshell.execDetached(cmd);
                        }
                    }
                }
            }
        }
    }
}
