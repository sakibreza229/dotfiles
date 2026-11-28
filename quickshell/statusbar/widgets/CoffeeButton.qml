import QtQuick
import Quickshell.Io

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
    color: coffeeMouse.containsMouse ? "#80313244" : "#4d1e1e2e"

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "coffee"
        color: coffeeButton.active ? "#f9e2af" : "#a6adc8"
        size: 14
    }

    MouseArea {
        id: coffeeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: coffeeButton.active = !coffeeButton.active
    }
}
