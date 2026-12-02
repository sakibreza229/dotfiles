import QtQuick
import "../../daemon/theme"
import "../../tools"

Row {
    id: indicatorWrapper

    visible: ScreenRecorderTool.isRecording
    spacing: 5
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "•"
        color: ThemeDaemon.textMuted
        font.pixelSize: 9
    }

    Rectangle {
        id: indicatorRoot

        height: 28
        width: recRow.implicitWidth + 14
        radius: 6
        anchors.verticalCenter: parent.verticalCenter
        color: recIndicatorMouse.containsMouse
            ? ThemeDaemon.accentRed
            : Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.18)

        Behavior on color { ColorAnimation { duration: 100 } }

        Row {
            id: recRow
            anchors.centerIn: parent
            spacing: 7

            Item {
                width: 10
                height: 10
                anchors.verticalCenter: parent.verticalCenter

                // Expanding pulse ring
                Rectangle {
                    id: pulseRing
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    color: recIndicatorMouse.containsMouse ? "#ffffff" : ThemeDaemon.accentRed

                    ParallelAnimation {
                        running: ScreenRecorderTool.isRecording
                        loops: Animation.Infinite

                        SequentialAnimation {
                            NumberAnimation { target: pulseRing; property: "scale"; from: 1.0; to: 2.1; duration: 900; easing.type: Easing.OutCubic }
                            PauseAnimation { duration: 200 }
                        }
                        SequentialAnimation {
                            NumberAnimation { target: pulseRing; property: "opacity"; from: 0.65; to: 0.0; duration: 900; easing.type: Easing.OutCubic }
                            PauseAnimation { duration: 200 }
                        }
                    }
                }

                // Solid red dot
                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    color: recIndicatorMouse.containsMouse ? "#ffffff" : ThemeDaemon.accentRed
                }
            }

            Text {
                text: ScreenRecorderTool.formattedTime
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: recIndicatorMouse.containsMouse ? "#ffffff" : ThemeDaemon.accentRed
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: recIndicatorMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ScreenRecorderTool.stopRecording()
        }
    }
}
