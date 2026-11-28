import QtQuick
import Quickshell
import "../../daemon/theme"

Rectangle {
    id: clipboardButton
    width: 28
    height: 28
    radius: 6
    color: clipMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "clipboard"
        color: ThemeDaemon.accentTertiary
        size: 14
    }

    MouseArea {
        id: clipMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["sh", "-c", "wl-paste --no-newline 2>/dev/null | wl-copy"])
    }
}
