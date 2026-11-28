import QtQuick
import "../../daemon/connectivity"

Rectangle {
    id: connectivityWidget

    property bool expanded: false

    height: 28
    width: connRow.implicitWidth + 10
    radius: 6
    color: "#4d1e1e2e"

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Row {
        id: connRow
        anchors.centerIn: parent
        spacing: 6

        // Chevron Toggle Button
        Rectangle {
            width: 18
            height: 18
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (connChevronMouse.containsMouse || connectivityWidget.expanded) ? "#80313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: connectivityWidget.expanded ? "chevron-right" : "chevron-left"
                color: connectivityWidget.expanded ? "#89b4fa" : "#a6adc8"
                size: 12
            }

            MouseArea {
                id: connChevronMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: connectivityWidget.expanded = !connectivityWidget.expanded
            }
        }

        // Wi-Fi Toggle Icon
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: wifiMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: WifiDaemon.enabled ? "wifi" : "wifi-off"
                level: WifiDaemon.connected ? 3 : 1
                color: WifiDaemon.enabled ? (WifiDaemon.connected ? "#89b4fa" : "#a6adc8") : "#6c7086"
                size: 14
            }

            MouseArea {
                id: wifiMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: WifiDaemon.toggle()
            }
        }

        // Bluetooth Toggle Icon
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: btMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: BluetoothDaemon.powered ? "bluetooth" : "bluetooth-off"
                color: BluetoothDaemon.powered ? (BluetoothDaemon.connected ? "#89b4fa" : "#cba6f7") : "#6c7086"
                size: 14
            }

            MouseArea {
                id: btMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: BluetoothDaemon.toggle()
            }
        }

        // Microphone Mute Toggle Icon (visible when expanded)
        Rectangle {
            visible: connectivityWidget.expanded
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: micMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: MicDaemon.muted ? "mic-off" : "mic"
                color: MicDaemon.muted ? "#f38ba8" : "#a6e3a1"
                size: 14
            }

            MouseArea {
                id: micMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MicDaemon.toggleMute()
            }
        }
    }
}
