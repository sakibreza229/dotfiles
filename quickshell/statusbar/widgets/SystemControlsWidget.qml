import QtQuick
import "../../daemon/system"
import "../../daemon/theme"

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

        // Brightness Controller (slider reveals on hover)
        Item {
            id: brightSection
            height: 28
            width: brightRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            HoverHandler {
                id: brightHover
            }

            Row {
                id: brightRow
                anchors.centerIn: parent
                spacing: 6

                VectorIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "sun"
                    color: ThemeDaemon.accentYellow
                    size: 14

                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Item {
                    id: brightTrackWrap
                    readonly property bool expanded: brightHover.hovered || brightSliderMouse.pressed
                    width: expanded ? 56 : 0
                    height: 14
                    clip: true
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on width {
                        NumberAnimation {
                            duration: 280
                            easing.type: Easing.OutCubic
                        }
                    }

                    Rectangle {
                        id: brightTrack
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: brightSliderMouse.pressed ? 7 : (brightHover.hovered ? 6 : 5)
                        radius: height / 2
                        color: ThemeDaemon.bgTrack
                        clip: true
                        opacity: brightTrackWrap.expanded ? 1.0 : 0.0

                        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            width: Math.max(0, Math.min(parent.width, (parent.width * BrightnessDaemon.brightness / 100)))
                            color: ThemeDaemon.accentYellow

                            Behavior on width {
                                enabled: !brightSliderMouse.pressed
                                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                            }
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        // Thumb dot
                        Rectangle {
                            x: Math.max(0, Math.min(brightTrack.width - width, (brightTrack.width * BrightnessDaemon.brightness / 100) - width / 2))
                            anchors.verticalCenter: parent.verticalCenter
                            width: brightSliderMouse.pressed ? 10 : 8
                            height: width
                            radius: width / 2
                            color: ThemeDaemon.textPrimary
                            visible: brightTrackWrap.expanded
                            opacity: brightTrackWrap.expanded ? 1.0 : 0.0

                            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                            Behavior on x { enabled: !brightSliderMouse.pressed; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }
                    }

                    MouseArea {
                        id: brightSliderMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true

                        function updateFromMouse(mouse) {
                            var xPos = Math.max(0, Math.min(brightTrack.width, mouse.x));
                            var pct = Math.round((xPos / brightTrack.width) * 100);
                            BrightnessDaemon.setBrightness(pct);
                        }

                        onPressed: mouse => updateFromMouse(mouse)
                        onPositionChanged: mouse => {
                            if (pressed) updateFromMouse(mouse);
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BrightnessDaemon.brightness + "%"
                    color: brightHover.hovered ? ThemeDaemon.accentYellow : ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium

                    Behavior on color { ColorAnimation { duration: 150 } }
                }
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
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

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
