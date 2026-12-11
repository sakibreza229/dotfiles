import QtQuick
import Quickshell.Io
import "../../daemon/theme"

Rectangle {
    id: coffeeButton

    property bool active: false

    Process {
        id: inhibitProc
        command: ["systemd-inhibit", "--what=idle", "--who=Quickshell", "--why=Caffeine mode", "sleep", "infinity"]
        running: coffeeButton.active
    }

    width: 28
    height: 28
    radius: 6
    color: coffeeMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "coffee"
        color: coffeeButton.active ? ThemeDaemon.accentYellow : ThemeDaemon.textSecondary
        size: 16
    }

    MouseArea {
        id: coffeeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: coffeeButton.active = !coffeeButton.active
    }
}
