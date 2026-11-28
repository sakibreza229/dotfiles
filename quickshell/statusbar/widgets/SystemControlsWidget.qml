import QtQuick
import "../../daemon/system"

Rectangle {
    id: systemControlsWidget

    readonly property bool batteryHovered: batteryHover.hovered

    height: 28
    width: sysRow.implicitWidth + 14
    radius: 6
    color: "#4d1e1e2e"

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
                    color: "#f9e2af"
                    size: 14
                }

                Rectangle {
                    id: brightTrack
                    readonly property bool expanded: brightHover.hovered || brightSliderMouse.pressed
                    width: expanded ? 50 : 0
                    height: 5
                    radius: 3
                    color: "#313244"
                    clip: true
                    visible: width > 0
                    opacity: expanded ? 1 : 0
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: Math.max(0, Math.min(parent.width, (parent.width * BrightnessDaemon.brightness / 100)))
                        color: "#f9e2af"

                        Behavior on width {
                            enabled: !brightSliderMouse.pressed
                            NumberAnimation { duration: 100 }
                        }
                    }

                    MouseArea {
                        id: brightSliderMouse
                        anchors.fill: parent
                        anchors.margins: -4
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
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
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

        // Volume Controller (slider reveals on hover)
        Item {
            id: volSection
            height: 28
            width: volRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            HoverHandler {
                id: volHover
            }

            Row {
                id: volRow
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    width: 18
                    height: 18
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: muteBtnMouse.containsMouse ? "#313244" : "transparent"

                    Behavior on color { ColorAnimation { duration: 100 } }

                    VectorIcon {
                        anchors.centerIn: parent
                        name: VolumeDaemon.muted ? "volume-muted" : "volume"
                        level: VolumeDaemon.volume > 50 ? 2 : (VolumeDaemon.volume > 0 ? 1 : 0)
                        color: VolumeDaemon.muted ? "#f38ba8" : "#89b4fa"
                        size: 14
                    }

                    MouseArea {
                        id: muteBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VolumeDaemon.toggleMute()
                    }
                }

                Rectangle {
                    id: volTrack
                    readonly property bool expanded: volHover.hovered || volSliderMouse.pressed
                    width: expanded ? 50 : 0
                    height: 5
                    radius: 3
                    color: "#313244"
                    clip: true
                    visible: width > 0
                    opacity: expanded ? 1 : 0
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: Math.max(0, Math.min(parent.width, (parent.width * (VolumeDaemon.muted ? 0 : VolumeDaemon.volume) / 100)))
                        color: VolumeDaemon.muted ? "#585b70" : "#89b4fa"

                        Behavior on width {
                            enabled: !volSliderMouse.pressed
                            NumberAnimation { duration: 100 }
                        }
                    }

                    MouseArea {
                        id: volSliderMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true

                        function updateFromMouse(mouse) {
                            var xPos = Math.max(0, Math.min(volTrack.width, mouse.x));
                            var pct = Math.round((xPos / volTrack.width) * 100);
                            VolumeDaemon.setVolume(pct);
                        }

                        onPressed: mouse => updateFromMouse(mouse)
                        onPositionChanged: mouse => {
                            if (pressed) updateFromMouse(mouse);
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: VolumeDaemon.muted ? "MUTE" : (VolumeDaemon.volume + "%")
                    color: VolumeDaemon.muted ? "#f38ba8" : "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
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

                // Profile-specific icon: battery (balanced/charging), leaf (power-saver), flame (performance)
                VectorIcon {
                    visible: BatteryDaemon.status !== "Charging"
                        && (PowerProfileDaemon.activeProfile === "performance" || PowerProfileDaemon.activeProfile === "power-saver")
                    anchors.verticalCenter: parent.verticalCenter
                    name: PowerProfileDaemon.activeProfile === "performance" ? "flame" : "leaf"
                    color: BatteryDaemon.accent
                    size: 14
                }

                Item {
                    visible: BatteryDaemon.status === "Charging"
                        || (PowerProfileDaemon.activeProfile !== "performance" && PowerProfileDaemon.activeProfile !== "power-saver")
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

                        // Charging bolt overlay
                        Text {
                            visible: BatteryDaemon.status === "Charging"
                            anchors.centerIn: parent
                            text: "󱐋"
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 8
                            font.bold: true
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
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }
}
