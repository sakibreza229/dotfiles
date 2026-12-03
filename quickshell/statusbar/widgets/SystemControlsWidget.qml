import QtQuick
import "../../daemon/system"
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: systemControlsWidget

    readonly property bool batteryHovered: batteryHover.hovered

    height: 28
    width: sysRow.implicitWidth + 14
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Row {
        id: sysRow
        anchors.centerIn: parent
        spacing: 8

        // Volume & Audio Device Indicator (opens AudioDevicePanel on hover)
        Item {
            id: volSection
            height: 28
            width: volRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            AudioDevicePanel {
                id: audioDevicePanel
            }

            readonly property bool anyAudioHovered: volHover.hovered || audioDevicePanel.cardHovered

            onAnyAudioHoveredChanged: {
                if (anyAudioHovered) {
                    audioCloseTimer.stop();
                    audioDevicePanel.open();
                } else {
                    audioCloseTimer.restart();
                }
            }

            Timer {
                id: audioCloseTimer
                interval: 180
                repeat: false
                onTriggered: {
                    if (!volSection.anyAudioHovered) {
                        audioDevicePanel.close();
                    }
                }
            }

            HoverHandler {
                id: volHover
            }

            Row {
                id: volRow
                anchors.centerIn: parent
                spacing: 5

                VectorIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "headphones"
                    color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ((volHover.hovered || audioDevicePanel.isOpen) ? "#a6d4ff" : ThemeDaemon.accent)
                    size: 14

                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: VolumeDaemon.muted ? "MUTE" : (VolumeDaemon.volume + "%")
                    color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ((volHover.hovered || audioDevicePanel.isOpen) ? "#a6d4ff" : ThemeDaemon.textPrimary)
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium

                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: audioDevicePanel.toggle()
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
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

        // Battery Percentage Indicator
        Item {
            id: batterySection
            height: 20
            width: batteryRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            HoverHandler {
                id: batteryHover
            }

            Row {
                id: batteryRow
                anchors.centerIn: parent
                spacing: 5

                // Charging thunder icon (replaces full battery icon when charging)
                VectorIcon {
                    visible: BatteryDaemon.status === "Charging"
                    anchors.verticalCenter: parent.verticalCenter
                    name: "bolt"
                    color: BatteryDaemon.accent
                    size: 18
                }

                // Profile-specific icon when not charging: leaf (power-saver), flame (performance)
                VectorIcon {
                    visible: BatteryDaemon.status !== "Charging"
                        && (PowerProfileDaemon.activeProfile === "performance" || PowerProfileDaemon.activeProfile === "power-saver")
                    anchors.verticalCenter: parent.verticalCenter
                    name: PowerProfileDaemon.activeProfile === "performance" ? "flame" : "leaf"
                    color: BatteryDaemon.accent
                    size: 14
                }

                // Battery icon (when not charging and balanced)
                Item {
                    visible: BatteryDaemon.status !== "Charging"
                        && PowerProfileDaemon.activeProfile !== "performance"
                        && PowerProfileDaemon.activeProfile !== "power-saver"
                    width: 18
                    height: 10
                    anchors.verticalCenter: parent.verticalCenter

                    // Battery body
                    Rectangle {
                        id: batBody
                        width: 15
                        height: 10
                        radius: 2
                        color: "transparent"
                        border.width: 1.4
                        border.color: BatteryDaemon.accent

                        // Fill level bar
                        Rectangle {
                            x: 2.2
                            y: 2.2
                            height: parent.height - 4.4
                            radius: 1
                            width: Math.max(0, (parent.width - 4.4) * BatteryDaemon.percentage / 100)
                            color: BatteryDaemon.accent

                            Behavior on width { NumberAnimation { duration: 200 } }
                        }
                    }

                    // Battery positive terminal nub
                    Rectangle {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 4
                        radius: 1
                        color: BatteryDaemon.accent
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BatteryDaemon.percentage + "%"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }
}
