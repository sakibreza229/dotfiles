import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: dateTimeModule

    property bool use24Hour: true
    property bool showSeconds: true

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    implicitHeight: 28
    implicitWidth: clockRow.implicitWidth + 18
    radius: 6
    color: clockMouseArea.containsMouse ? "#80313244" : "#4d1e1e2e"

    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: clockRow
        anchors.centerIn: parent
        spacing: 6

        Row {
            spacing: 5
            Layout.alignment: Qt.AlignVCenter

            VectorIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "calendar"
                color: "#a6adc8"
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(clock.date, "ddd, MMM d")
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }

        Text {
            text: "•"
            color: "#585b70"
            font.pixelSize: 10
        }

        Row {
            spacing: 5
            Layout.alignment: Qt.AlignVCenter

            VectorIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "clock"
                color: "#89b4fa"
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatTime(clock.date, dateTimeModule.use24Hour
                    ? (dateTimeModule.showSeconds ? "HH:mm:ss" : "HH:mm")
                    : (dateTimeModule.showSeconds ? "hh:mm:ss AP" : "hh:mm AP"))
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }
    }

    // Left-click: 24h/12h, Right-click: seconds
    MouseArea {
        id: clockMouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                dateTimeModule.use24Hour = !dateTimeModule.use24Hour;
            } else if (mouse.button === Qt.RightButton) {
                dateTimeModule.showSeconds = !dateTimeModule.showSeconds;
            }
        }
    }
}
