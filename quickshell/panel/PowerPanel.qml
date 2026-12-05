import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: powerPanel

    property bool isOpen: false
    onIsOpenChanged: ThemeDaemon.powerPanelOpen = isOpen

    readonly property var actions: [
        { id: "lock",      label: "Lock",      icon: "lock",      color: ThemeDaemon.accentYellow,    cmd: ["sh", "-c", "if command -v hyprlock >/dev/null 2>&1; then hyprlock; else notify-send -u normal -a 'Power Menu' 'Lock Unavailable' 'hyprlock is not installed (sudo pacman -S hyprlock)'; fi"] },
        { id: "logout",    label: "Logout",    icon: "logout",    color: ThemeDaemon.accentGreen,     cmd: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1 || loginctl terminate-user \"$USER\""] },
        { id: "sleep",     label: "Sleep",     icon: "sleep",     color: ThemeDaemon.accent,          cmd: ["systemctl", "suspend"] },
        { id: "hibernate", label: "Hibernate", icon: "hibernate", color: ThemeDaemon.accentSecondary, cmd: ["sh", "-c", "if grep -qw disk /sys/power/state 2>/dev/null && grep -q 'resume=' /proc/cmdline 2>/dev/null && swapon --noheadings 2>/dev/null | grep -q .; then systemctl hibernate || notify-send -u normal -a 'Power Menu' 'Hibernation Failed' 'You must set up hibernation prerequisites first. Check our GitHub repo for details.'; else notify-send -u normal -a 'Power Menu' 'Hibernation Not Configured' 'You must set up hibernation prerequisites first. Check our GitHub repo for details.'; fi"] },
        { id: "restart",   label: "Restart",   icon: "restart",   color: ThemeDaemon.accentPeach,     cmd: ["systemctl", "reboot"] },
        { id: "shutdown",  label: "Shutdown",  icon: "power",     color: ThemeDaemon.accentRed,       cmd: ["systemctl", "poweroff"] }
    ]

    function open()   { isOpen = true;  }
    function close()  { isOpen = false; }
    function toggle() { isOpen ? close() : open(); }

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

    MouseArea {
        anchors.fill: parent
        enabled: powerPanel.isOpen
        onClicked: powerPanel.close()
    }

    Item {
        id: dockWrap

        readonly property int earSize: 28
        readonly property int cornerRadius: 20
        readonly property int bodyWidth: 84
        readonly property int bodyHeight: contentCol.implicitHeight + 28

        anchors.right: parent.right
        anchors.rightMargin: ThemeDaemon.notificationPanelOpen ? ThemeDaemon.notificationPanelWidth : 0
        anchors.verticalCenter: parent.verticalCenter
        Behavior on anchors.rightMargin { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        width: bodyWidth
        height: bodyHeight + earSize * 2

        focus: powerPanel.isOpen
        Keys.onEscapePressed: powerPanel.close()

        opacity: powerPanel.isOpen ? 1.0 : 0.0
        transform: Translate {
            x: powerPanel.isOpen ? 0 : 80
            Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Concave-ear dock silhouette matching the screenshot
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: ThemeDaemon.bgBase

                startX: dockWrap.bodyWidth
                startY: 0

                // Top-right concave flare into screen edge
                PathQuad {
                    x: dockWrap.bodyWidth - dockWrap.earSize
                    y: dockWrap.earSize
                    controlX: dockWrap.bodyWidth
                    controlY: dockWrap.earSize
                }
                // Top edge
                PathLine {
                    x: dockWrap.cornerRadius
                    y: dockWrap.earSize
                }
                // Top-left convex corner
                PathQuad {
                    x: 0
                    y: dockWrap.earSize + dockWrap.cornerRadius
                    controlX: 0
                    controlY: dockWrap.earSize
                }
                // Left edge
                PathLine {
                    x: 0
                    y: dockWrap.earSize + dockWrap.bodyHeight - dockWrap.cornerRadius
                }
                // Bottom-left convex corner
                PathQuad {
                    x: dockWrap.cornerRadius
                    y: dockWrap.earSize + dockWrap.bodyHeight
                    controlX: 0
                    controlY: dockWrap.earSize + dockWrap.bodyHeight
                }
                // Bottom edge
                PathLine {
                    x: dockWrap.bodyWidth - dockWrap.earSize
                    y: dockWrap.earSize + dockWrap.bodyHeight
                }
                // Bottom-right concave flare into screen edge
                PathQuad {
                    x: dockWrap.bodyWidth
                    y: dockWrap.earSize * 2 + dockWrap.bodyHeight
                    controlX: dockWrap.bodyWidth
                    controlY: dockWrap.earSize + dockWrap.bodyHeight
                }
                // Close along screen edge
                PathLine {
                    x: dockWrap.bodyWidth
                    y: 0
                }
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: contentCol
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 0
            spacing: 8

            Repeater {
                model: powerPanel.actions

                delegate: ColumnLayout {
                    id: actionSlot
                    required property var modelData
                    required property int index
                    spacing: 8

                    // Center kurukuru.gif between the first 3 and last 3 power buttons
                    AnimatedImage {
                        visible: actionSlot.index === 3
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 54
                        source: Qt.resolvedUrl("../assets/kurukuru.gif")
                        fillMode: Image.PreserveAspectFit
                        playing: powerPanel.isOpen && visible
                        smooth: true
                    }

                    Rectangle {
                        id: squircle

                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 60
                        radius: 16
                        color: btnMouse.containsMouse ? actionSlot.modelData.color : ThemeDaemon.bgPill
                        scale: btnMouse.containsMouse ? 1.06 : 1.0

                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3

                            VectorIcon {
                                Layout.alignment: Qt.AlignHCenter
                                name: actionSlot.modelData.icon
                                color: btnMouse.containsMouse ? ThemeDaemon.bgBase : actionSlot.modelData.color
                                size: 22

                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                visible: btnMouse.containsMouse
                                text: actionSlot.modelData.label
                                color: btnMouse.containsMouse ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 9
                                font.weight: Font.Medium

                                Behavior on color { ColorAnimation { duration: 140 } }
                            }
                        }

                        MouseArea {
                            id: btnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var cmd = actionSlot.modelData.cmd;
                                powerPanel.close();
                                Quickshell.execDetached(cmd);
                            }
                        }
                    }
                }
            }
        }
    }
}
