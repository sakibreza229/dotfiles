import QtQuick
import QtQuick.Controls
import "../../daemon/theme"

Rectangle {
    id: notificationButton

    // Bound from parent (statusbar.qml)
    property var panel: null
    readonly property int unreadCount: panel ? panel.unreadCount : 0

    width: 28
    height: 28
    radius: 6
    color: (panel && panel.isOpen) || notifMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    VectorIcon {
        anchors.centerIn: parent
        name: "bell"
        color: (panel && panel.isOpen) ? ThemeDaemon.accentSecondary : ThemeDaemon.textSecondary
        size: 16

        Behavior on color { ColorAnimation { duration: 150 } }
    }

    // Unread dot
    Rectangle {
        visible: notificationButton.unreadCount > 0
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 4
        width: 7
        height: 7
        radius: 3.5
        color: ThemeDaemon.accentRed
    }

    MouseArea {
        id: notifMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { if (notificationButton.panel) notificationButton.panel.toggle() }
    }
}
