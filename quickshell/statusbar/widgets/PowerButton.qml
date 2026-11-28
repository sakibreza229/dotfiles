import QtQuick
import Quickshell

Rectangle {
    id: powerButton

    width: 28
    height: 28
    radius: 6
    color: powerMouse.containsMouse ? "#80313244" : "#4d1e1e2e"

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "power"
        color: "#f38ba8"
        size: 14
    }

    MouseArea {
        id: powerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["sh", "-c", "command -v wlogout >/dev/null 2>&1 && wlogout || loginctl lock-session"])
    }
}
