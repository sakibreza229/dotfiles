import QtQuick
import QtQuick.Layouts
import "../../daemon/theme"
import "../../daemon/system"
import "../../statusbar/widgets"
import ".."

ColumnLayout {
    Layout.fillWidth: true
    spacing: 10

    // Brightness Slider Row
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        VectorIcon {
            name: "sun"
            color: ThemeDaemon.accent
            size: 16
        }

        Item {
            Layout.fillWidth: true
            height: 28

            Rectangle {
                id: notifBrightTrack
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 20
                radius: 10
                color: ThemeDaemon.bgPill

                Rectangle {
                    height: parent.height
                    radius: 10
                    width: Math.max(10, Math.min(parent.width - 6, (parent.width - 6) * BrightnessDaemon.brightness / 100))
                    color: ThemeDaemon.accent

                    Behavior on width {
                        enabled: !notifBrightMouse.pressed
                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                    }
                }
            }

            Rectangle {
                x: Math.max(0, Math.min(parent.width - width, (parent.width - 6) * BrightnessDaemon.brightness / 100 + 2))
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 26
                radius: 1.5
                color: ThemeDaemon.accent

                Behavior on x {
                    enabled: !notifBrightMouse.pressed
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: notifBrightMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                function updateFromMouse(mouse) {
                    var xPos = Math.max(0, Math.min(parent.width, mouse.x));
                    BrightnessDaemon.setBrightness(Math.round((xPos / parent.width) * 100));
                }

                onPressed: mouse => updateFromMouse(mouse)
                onPositionChanged: mouse => { if (pressed) updateFromMouse(mouse); }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.AllPointerTypes
                onWheel: event => {
                    var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                    if (dy > 0) BrightnessDaemon.stepBrightness(5);
                    else if (dy < 0) BrightnessDaemon.stepBrightness(-5);
                }
            }
        }

        Text {
            text: BrightnessDaemon.brightness + "%"
            color: ThemeDaemon.textPrimary
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 11
            font.weight: Font.Medium
            Layout.preferredWidth: 36
            horizontalAlignment: Text.AlignRight
        }
    }

    // Volume Slider Row
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            width: 18
            height: 18
            color: "transparent"

            VectorIcon {
                anchors.centerIn: parent
                name: VolumeDaemon.muted ? "volume-muted" : "volume"
                level: VolumeDaemon.volume > 50 ? 2 : 1
                color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent
                size: 16
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: VolumeDaemon.toggleMute()
            }
        }

        Item {
            Layout.fillWidth: true
            height: 28

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 20
                radius: 10
                color: ThemeDaemon.bgPill

                Rectangle {
                    height: parent.height
                    radius: 10
                    width: VolumeDaemon.muted ? 0 : Math.max(10, Math.min(parent.width - 6, (parent.width - 6) * VolumeDaemon.volume / 100))
                    color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent

                    Behavior on width {
                        enabled: !notifVolMouse.pressed
                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                    }
                }
            }

            Rectangle {
                x: VolumeDaemon.muted ? 2 : Math.max(0, Math.min(parent.width - width, (parent.width - 6) * VolumeDaemon.volume / 100 + 2))
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 26
                radius: 1.5
                color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent

                Behavior on x {
                    enabled: !notifVolMouse.pressed
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: notifVolMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                function updateFromMouse(mouse) {
                    var xPos = Math.max(0, Math.min(parent.width, mouse.x));
                    VolumeDaemon.setVolume(Math.round((xPos / parent.width) * 100));
                }

                onPressed: mouse => updateFromMouse(mouse)
                onPositionChanged: mouse => { if (pressed) updateFromMouse(mouse); }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.AllPointerTypes
                onWheel: event => {
                    var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                    if (dy > 0) VolumeDaemon.stepVolume(5);
                    else if (dy < 0) VolumeDaemon.stepVolume(-5);
                }
            }
        }

        Text {
            text: VolumeDaemon.muted ? "Mute" : (VolumeDaemon.volume + "%")
            color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.textPrimary
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 11
            font.weight: Font.Medium
            Layout.preferredWidth: 36
            horizontalAlignment: Text.AlignRight
        }
    }
}
