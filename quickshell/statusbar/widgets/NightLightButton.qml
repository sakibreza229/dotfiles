import QtQuick
import Quickshell.Io
import "../../daemon/theme"

Rectangle {
    id: nightLightButton

    property bool active: false

    Process {
        id: nightProc
        command: ["hyprsunset", "-t", "4000"]
        running: nightLightButton.active
    }

    width: 28
    height: 28
    radius: 6
    color: nightMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: nightLightButton.active ? "sun" : "moon"
        color: nightLightButton.active ? ThemeDaemon.accentYellow : ThemeDaemon.textSecondary
        size: 14
    }

    MouseArea {
        id: nightMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: nightLightButton.active = !nightLightButton.active
    }
}
