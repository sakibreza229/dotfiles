import QtQuick
import Quickshell
import "../../daemon/theme"

Rectangle {
    id: dateWidget

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    implicitHeight: 28
    implicitWidth: dateText.implicitWidth + 4
    color: "transparent"

    Text {
        id: dateText
        anchors.centerIn: parent
        text: Qt.formatDate(clock.date, "ddd, MMM d")
        color: ThemeDaemon.textPrimary
        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
