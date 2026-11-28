import QtQuick
import Quickshell
import "../../daemon/theme"

Rectangle {
    id: archButton

    signal clicked()

    width: 30
    height: 28
    radius: 6
    color: archMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        anchors.centerIn: parent
        text: "󰣇"
        color: "#1793d1"
        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
        font.pixelSize: 15
    }

    MouseArea {
        id: archMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: archButton.clicked()
    }
}
