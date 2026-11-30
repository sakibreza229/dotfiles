import QtQuick
import Quickshell
import "../../daemon/theme"

Rectangle {
    id: timeWidget

    property bool use24Hour: true
    property bool showSeconds: true

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    implicitHeight: 22
    implicitWidth: timeText.implicitWidth + 8
    radius: 4
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: timeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        id: timeText
        anchors.centerIn: parent
        text: Qt.formatTime(clock.date, timeWidget.use24Hour
            ? (timeWidget.showSeconds ? "HH:mm:ss" : "HH:mm")
            : (timeWidget.showSeconds ? "hh:mm:ss AP" : "hh:mm AP"))
        color: ThemeDaemon.textPrimary
        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    // Left-click: 24h/12h, Right-click: seconds
    MouseArea {
        id: timeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                timeWidget.use24Hour = !timeWidget.use24Hour;
            } else if (mouse.button === Qt.RightButton) {
                timeWidget.showSeconds = !timeWidget.showSeconds;
            }
        }
    }
}
