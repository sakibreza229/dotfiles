import QtQuick
import "../../daemon/theme"

Rectangle {
    id: nightLightButton

    readonly property bool active: ThemeDaemon.nightLightActive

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
        onClicked: ThemeDaemon.toggleNightLight()
    }
}
