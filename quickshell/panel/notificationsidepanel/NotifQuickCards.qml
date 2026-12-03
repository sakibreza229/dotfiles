import QtQuick
import QtQuick.Layouts
import "../../daemon/theme"
import "../../daemon/connectivity"
import "../../statusbar/widgets"
import ".."

Rectangle {
    id: cardsRoot

    property bool dnd: false
    signal toggleDnd()

    Layout.fillWidth: true
    Layout.preferredHeight: 142
    radius: 20
    color: ThemeDaemon.bgPill
    border.color: ThemeDaemon.borderSoft
    border.width: 1

    GridLayout {
        anchors.fill: parent
        anchors.margins: 10
        columns: 2
        rowSpacing: 6
        columnSpacing: 6

        // Wi-Fi Pill
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 20
            color: WifiDaemon.enabled
                ? (wifiCardMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent)
                : (wifiCardMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

            Behavior on color { ColorAnimation { duration: 130 } }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 12
                }
                spacing: 10

                VectorIcon {
                    name: WifiDaemon.enabled ? "wifi" : "wifi-off"
                    level: WifiDaemon.connected ? 3 : 1
                    color: WifiDaemon.enabled ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    size: 18
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: "Wi-Fi"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: WifiDaemon.enabled ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: WifiDaemon.connected && WifiDaemon.activeSsid.length > 0
                            ? WifiDaemon.activeSsid
                            : (WifiDaemon.enabled ? "Disconnected" : "Off")
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        color: WifiDaemon.enabled ? Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.8) : ThemeDaemon.textMuted
                    }
                }

                Text {
                    text: "›"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: WifiDaemon.enabled ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                }
            }

            MouseArea {
                id: wifiCardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: WifiDaemon.toggle()
            }
        }

        // Bluetooth Pill
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 20
            color: BluetoothDaemon.powered
                ? (btCardMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent)
                : (btCardMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

            Behavior on color { ColorAnimation { duration: 130 } }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 12
                }
                spacing: 10

                VectorIcon {
                    name: BluetoothDaemon.powered ? "bluetooth" : "bluetooth-off"
                    color: BluetoothDaemon.powered ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    size: 18
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: "Bluetooth"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: BluetoothDaemon.powered ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: BluetoothDaemon.connected
                            ? "Connected"
                            : (BluetoothDaemon.powered ? "Not connected" : "Off")
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        color: BluetoothDaemon.powered ? Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.8) : ThemeDaemon.textMuted
                    }
                }

                Text {
                    text: "›"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: BluetoothDaemon.powered ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                }
            }

            MouseArea {
                id: btCardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: BluetoothDaemon.toggle()
            }
        }

        // Do Not Disturb Pill
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 20
            color: cardsRoot.dnd
                ? (dndCardMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent)
                : (dndCardMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

            Behavior on color { ColorAnimation { duration: 130 } }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 12
                }
                spacing: 10

                VectorIcon {
                    name: cardsRoot.dnd ? "bell-off" : "bell"
                    color: cardsRoot.dnd ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    size: 18
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: "Do Not Disturb"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        color: cardsRoot.dnd ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: cardsRoot.dnd ? "On" : "Off"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        color: cardsRoot.dnd ? Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.8) : ThemeDaemon.textMuted
                    }
                }
            }

            MouseArea {
                id: dndCardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: cardsRoot.toggleDnd()
            }
        }

        // Night Light Pill
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 20
            color: ThemeDaemon.nightLightActive
                ? (nightCardMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent)
                : (nightCardMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

            Behavior on color { ColorAnimation { duration: 130 } }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 12
                }
                spacing: 10

                VectorIcon {
                    name: "sun"
                    color: ThemeDaemon.nightLightActive ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    size: 18
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: "Night Light"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: ThemeDaemon.nightLightActive ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                    }

                    Text {
                        Layout.fillWidth: true
                        text: ThemeDaemon.nightLightActive ? "On" : "Off"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        color: ThemeDaemon.nightLightActive ? Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.8) : ThemeDaemon.textMuted
                    }
                }
            }

            MouseArea {
                id: nightCardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ThemeDaemon.toggleNightLight()
            }
        }
    }
}
