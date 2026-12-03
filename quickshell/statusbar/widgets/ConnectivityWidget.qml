import QtQuick
import "../../daemon/connectivity"
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: connectivityWidget

    property var screenRef: null
    property real panelAnchorX: 12
    property bool expanded: false

    WifiPanel {
        id: wifiPanel
        screenRef: connectivityWidget.screenRef
        anchorX: connectivityWidget.panelAnchorX
    }

    BluetoothPanel {
        id: btPanel
        screenRef: connectivityWidget.screenRef
        anchorX: connectivityWidget.panelAnchorX
    }

    height: 28
    width: connRow.implicitWidth + 10
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Row {
        id: connRow
        anchors.centerIn: parent
        spacing: 6

        // Chevron Toggle Button
        Rectangle {
            id: connChevronBtn
            width: connChevronMouse.containsMouse ? 24 : 18
            height: connChevronMouse.containsMouse ? 22 : 18
            radius: 5
            anchors.verticalCenter: parent.verticalCenter
            color: (connChevronMouse.containsMouse || connectivityWidget.expanded) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }
            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

            VectorIcon {
                anchors.centerIn: parent
                name: connectivityWidget.expanded ? "chevron-right" : "chevron-left"
                color: connectivityWidget.expanded ? ThemeDaemon.accent : (connChevronMouse.containsMouse ? ThemeDaemon.textBody : ThemeDaemon.textSecondary)
                size: connChevronMouse.containsMouse ? 13 : 12

                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on size { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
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
            color: wifiMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: WifiDaemon.enabled ? "wifi" : "wifi-off"
                level: WifiDaemon.connected ? 3 : 1
                color: WifiDaemon.enabled ? (WifiDaemon.connected ? ThemeDaemon.accent : ThemeDaemon.textSecondary) : ThemeDaemon.textMuted
                size: 14
            }

            MouseArea {
                id: wifiMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        WifiDaemon.toggle();
                    } else {
                        if (btPanel.isOpen) btPanel.close();
                        wifiPanel.toggle();
                    }
                }
            }
        }

        // Bluetooth Toggle Icon
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: btMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: BluetoothDaemon.powered ? "bluetooth" : "bluetooth-off"
                color: BluetoothDaemon.powered ? (BluetoothDaemon.connected ? ThemeDaemon.accent : ThemeDaemon.accentSecondary) : ThemeDaemon.textMuted
                size: 14
            }

            MouseArea {
                id: btMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        BluetoothDaemon.toggle();
                    } else {
                        if (wifiPanel.isOpen) wifiPanel.close();
                        btPanel.toggle();
                    }
                }
            }
        }

        // Ethernet Icon (visible when expanded)
        Rectangle {
            visible: connectivityWidget.expanded
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: "transparent"

            VectorIcon {
                anchors.centerIn: parent
                name: EthernetDaemon.connected ? "ethernet" : "ethernet-off"
                color: EthernetDaemon.connected ? ThemeDaemon.accentGreen : ThemeDaemon.textMuted
                size: 14
            }
        }
    }
}
