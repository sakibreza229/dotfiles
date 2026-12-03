import QtQuick
import QtQuick.Layouts
import Quickshell
import "../daemon/connectivity"
import "../daemon/system"
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: audioPanel

    property bool isOpen: false
    readonly property bool cardHovered: cardHover.hovered

    function open() {
        AudioDeviceDaemon.refresh();
        isOpen = true;
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    component VolumeControlRow: Rectangle {
        id: volCtrl

        property int value: 0
        property bool muted: false
        property string activeIcon: "volume"
        property string mutedIcon: "volume-muted"
        property color accentColor: ThemeDaemon.accent
        signal toggleMuteClicked()
        signal valueChangedRequest(int pct)
        signal stepRequest(int delta)

        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: 8
        color: ThemeDaemon.bgPill

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 10
            spacing: 8

            Rectangle {
                width: 24
                height: 24
                radius: 5
                color: muteMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: volCtrl.muted ? volCtrl.mutedIcon : volCtrl.activeIcon
                    level: volCtrl.value > 50 ? 2 : (volCtrl.value > 0 ? 1 : 0)
                    color: volCtrl.muted ? ThemeDaemon.accentRed : volCtrl.accentColor
                    size: 14
                }

                MouseArea {
                    id: muteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: volCtrl.toggleMuteClicked()
                }
            }

            Item {
                id: sliderWrap
                Layout.fillWidth: true
                height: 16

                Rectangle {
                    id: sliderTrack
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: sliderMouse.pressed ? 7 : 5
                    radius: height / 2
                    color: ThemeDaemon.bgTrack
                    Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: Math.max(0, Math.min(parent.width, parent.width * (volCtrl.muted ? 0 : volCtrl.value) / 100))
                        color: volCtrl.muted ? "#585b70" : volCtrl.accentColor
                        Behavior on width {
                            enabled: !sliderMouse.pressed
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }
                    }

                    Rectangle {
                        x: Math.max(0, Math.min(sliderTrack.width - width, (sliderTrack.width * (volCtrl.muted ? 0 : volCtrl.value) / 100) - width / 2))
                        anchors.verticalCenter: parent.verticalCenter
                        width: sliderMouse.pressed ? 11 : 9
                        height: width
                        radius: width / 2
                        color: ThemeDaemon.textPrimary
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                        Behavior on x {
                            enabled: !sliderMouse.pressed
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }
                    }
                }

                MouseArea {
                    id: sliderMouse
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    function updateFromMouse(mouse) {
                        var xPos = Math.max(0, Math.min(sliderTrack.width, mouse.x));
                        var pct = Math.round((xPos / sliderTrack.width) * 100);
                        volCtrl.valueChangedRequest(pct);
                    }

                    onPressed: mouse => updateFromMouse(mouse)
                    onPositionChanged: mouse => {
                        if (pressed) updateFromMouse(mouse);
                    }
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.AllPointerTypes
                    onWheel: event => {
                        var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                        if (dy > 0) volCtrl.stepRequest(5);
                        else if (dy < 0) volCtrl.stepRequest(-5);
                    }
                }
            }

            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
                text: volCtrl.muted ? "MUTE" : (volCtrl.value + "%")
                color: volCtrl.muted ? ThemeDaemon.accentRed : ThemeDaemon.textBody
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
                font.weight: Font.Medium
            }
        }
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
        enabled: audioPanel.isOpen
        onClicked: audioPanel.close()
    }

    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 6
        anchors.rightMargin: 120
        width: 300
        height: contentCol.implicitHeight + 24
        radius: 12
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        focus: audioPanel.isOpen
        Keys.onEscapePressed: audioPanel.close()

        opacity: audioPanel.isOpen ? 1.0 : 0.0
        scale: audioPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopRight

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        HoverHandler {
            id: cardHover
        }

        ColumnLayout {
            id: contentCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 12
            }
            spacing: 8

            // Output Devices Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                VectorIcon {
                    name: "volume"
                    level: 2
                    color: ThemeDaemon.accent
                    size: 13
                }

                Text {
                    text: "Output Device"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }

            VolumeControlRow {
                value: VolumeDaemon.volume
                muted: VolumeDaemon.muted
                activeIcon: "volume"
                mutedIcon: "volume-muted"
                accentColor: ThemeDaemon.accent
                onToggleMuteClicked: VolumeDaemon.toggleMute()
                onValueChangedRequest: pct => VolumeDaemon.setVolume(pct)
                onStepRequest: delta => VolumeDaemon.stepVolume(delta)
            }

            // Output Devices List
            Repeater {
                model: AudioDeviceDaemon.sinks

                delegate: Rectangle {
                    id: sinkRow
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 7
                    color: modelData.isDefault
                        ? ThemeDaemon.bgHover
                        : (sinkMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)
                    border.color: modelData.isDefault ? "#6689b4fa" : "transparent"
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Rectangle {
                            width: 7
                            height: 7
                            radius: 3.5
                            color: sinkRow.modelData.isDefault ? ThemeDaemon.accent : "#585b70"
                        }

                        Text {
                            Layout.fillWidth: true
                            text: sinkRow.modelData.description
                            color: sinkRow.modelData.isDefault ? ThemeDaemon.textPrimary : ThemeDaemon.textBody
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: sinkMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AudioDeviceDaemon.setDefaultSink(sinkRow.modelData.name)
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: ThemeDaemon.border
            }

            // Input Devices Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                VectorIcon {
                    name: "mic"
                    color: ThemeDaemon.accentGreen
                    size: 13
                }

                Text {
                    text: "Input Device"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }

            VolumeControlRow {
                value: MicDaemon.volume
                muted: MicDaemon.muted
                activeIcon: "mic"
                mutedIcon: "mic-off"
                accentColor: ThemeDaemon.accentGreen
                onToggleMuteClicked: MicDaemon.toggleMute()
                onValueChangedRequest: pct => MicDaemon.setVolume(pct)
                onStepRequest: delta => MicDaemon.stepVolume(delta)
            }

            // Input Devices List
            Repeater {
                model: AudioDeviceDaemon.sources

                delegate: Rectangle {
                    id: sourceRow
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 7
                    color: modelData.isDefault
                        ? ThemeDaemon.bgHover
                        : (sourceMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)
                    border.color: modelData.isDefault ? "#66a6e3a1" : "transparent"
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Rectangle {
                            width: 7
                            height: 7
                            radius: 3.5
                            color: sourceRow.modelData.isDefault ? ThemeDaemon.accentGreen : "#585b70"
                        }

                        Text {
                            Layout.fillWidth: true
                            text: sourceRow.modelData.description
                            color: sourceRow.modelData.isDefault ? ThemeDaemon.textPrimary : ThemeDaemon.textBody
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: sourceMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AudioDeviceDaemon.setDefaultSource(sourceRow.modelData.name)
                    }
                }
            }
        }
    }
}
