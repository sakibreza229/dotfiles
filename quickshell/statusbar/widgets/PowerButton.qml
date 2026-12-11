import QtQuick
import Quickshell
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: powerButton

    width: 28
    height: 28
    radius: 6
    color: (powerPanel.isOpen || powerMouse.containsMouse) ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "power"
        color: ThemeDaemon.accentRed
        size: 16
    }

    PowerPanel {
        id: powerPanel
    }

    MouseArea {
        id: powerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: powerPanel.toggle()
    }
}
