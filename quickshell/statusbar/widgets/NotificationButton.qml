import QtQuick

Rectangle {
    id: notificationButton

    property bool muted: false

    width: 28
    height: 28
    radius: 6
    color: notifMouse.containsMouse ? "#80313244" : "#4d1e1e2e"

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: notificationButton.muted ? "bell-off" : "bell"
        color: notificationButton.muted ? "#6c7086" : "#cba6f7"
        size: 14
    }

    MouseArea {
        id: notifMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: notificationButton.muted = !notificationButton.muted
    }
}
