import QtQuick
import "../../daemon/theme"
import "../../tools"

Rectangle {
    id: indicatorRoot

    visible: ScreenRecorderTool.isRecording
    width: 22
    height: 22
    radius: 11
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: recIndicatorMouse.containsMouse
        ? ThemeDaemon.accentRed
        : Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.18)

    Behavior on color { ColorAnimation { duration: 100 } }

    Rectangle {
        width: 8
        height: 8
        radius: 4
        anchors.centerIn: parent
        color: recIndicatorMouse.containsMouse ? "#ffffff" : ThemeDaemon.accentRed

        SequentialAnimation on opacity {
            running: ScreenRecorderTool.isRecording
            loops: Animation.Infinite
            NumberAnimation { to: 0.2; duration: 550 }
            NumberAnimation { to: 1.0; duration: 550 }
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
