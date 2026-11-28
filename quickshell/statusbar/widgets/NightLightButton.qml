import QtQuick
import Quickshell.Io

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
    color: nightMouse.containsMouse ? "#80313244" : "#4d1e1e2e"

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: nightLightButton.active ? "sun" : "moon"
        color: nightLightButton.active ? "#f9e2af" : "#a6adc8"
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
