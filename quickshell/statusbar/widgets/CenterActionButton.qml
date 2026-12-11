import QtQuick
import "../../daemon/theme"

Rectangle {
    id: centerActionBtn

    width: 28
    height: 28
    radius: 6
    color: btnMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "terminal"
        color: btnMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textSecondary
        size: 16
    }

    MouseArea {
        id: btnMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
    }
}
