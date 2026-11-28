import QtQuick
import Quickshell

Rectangle {
    id: clipboardButton
    width: 28
    height: 28
    radius: 6
    color: clipMouse.containsMouse ? "#80313244" : "#4d1e1e2e"

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "clipboard"
        color: "#94e2d5"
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
