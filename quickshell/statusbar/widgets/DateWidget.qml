import QtQuick
import Quickshell
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: dateWidget

    property var screenRef: null

    CalendarPanel {
        id: calendarPanel
        screenRef: dateWidget.screenRef
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    implicitHeight: 24
    implicitWidth: dateText.implicitWidth + 6
    radius: 4
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: (dateMouse.containsMouse || calendarPanel.isOpen) ? ThemeDaemon.bgHover : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        id: dateText
        anchors.centerIn: parent
        text: Qt.formatDate(clock.date, "ddd, MMM d")
        color: calendarPanel.isOpen ? ThemeDaemon.accent : ThemeDaemon.textPrimary
        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
        font.pixelSize: 13
        font.weight: Font.Medium

        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: dateMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: calendarPanel.toggle()
    }
}
