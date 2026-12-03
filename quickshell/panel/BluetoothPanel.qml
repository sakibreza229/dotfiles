import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../daemon/connectivity"
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: btPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12

    screen: screenRef
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0
    visible: isOpen || card.opacity > 0.01

    function open() {
        BluetoothDaemon.errorMessage = "";
        isOpen = true;
        if (BluetoothDaemon.powered) {
            BluetoothDaemon.startScan();
        }
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    MouseArea {
        anchors.fill: parent
        enabled: btPanel.isOpen
        onClicked: btPanel.close()
    }

    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((btPanel.width - width - 8), btPanel.anchorX))
        width: 340
        height: 440
        radius: 14
        color: ThemeDaemon.bgElevated
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: btPanel.isOpen ? 1.0 : 0.0
        scale: btPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: btPanel.close()

        MouseArea {
            anchors.fill: parent
            z: -1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                VectorIcon {
                    name: BluetoothDaemon.powered ? "bluetooth" : "bluetooth-off"
                    color: BluetoothDaemon.powered ? ThemeDaemon.accent : ThemeDaemon.textMuted
                    size: 16
                }

                Text {
                    text: "Bluetooth"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: ThemeDaemon.textPrimary
                    Layout.fillWidth: true
                }

                // Scan / Refresh button
                Rectangle {
                    visible: BluetoothDaemon.powered
                    width: 26
                    height: 22
                    radius: 6
                    color: scanMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: BluetoothDaemon.scanning ? "…" : "󰑐"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        color: BluetoothDaemon.scanning ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BluetoothDaemon.startScan()
                    }
                }

                // Power Toggle Switch
                Rectangle {
                    width: 38
                    height: 20
                    radius: 10
                    color: BluetoothDaemon.powered ? ThemeDaemon.accent : ThemeDaemon.bgTrack
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: BluetoothDaemon.powered ? parent.width - width - 3 : 3
                        color: ThemeDaemon.bgBase
                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BluetoothDaemon.toggle()
                    }
                }

                // Close button
                Rectangle {
                    width: 22
                    height: 22
                    radius: 6
                    color: closeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        color: ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: btPanel.close()
                    }
                }
            }

            // Error Banner
            Rectangle {
                visible: BluetoothDaemon.errorMessage.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                radius: 7
                color: Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.16)

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 16
                    text: BluetoothDaemon.errorMessage
                    color: ThemeDaemon.accentRed
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // Disabled State
            Item {
                visible: !BluetoothDaemon.powered
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    VectorIcon {
                        Layout.alignment: Qt.AlignHCenter
                        name: "bluetooth-off"
                        color: ThemeDaemon.textMuted
                        size: 28
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Bluetooth is turned off"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        color: ThemeDaemon.textMuted
                    }
                }
            }

            // Devices List
            ListView {
                id: devList
                visible: BluetoothDaemon.powered
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: BluetoothDaemon.devices

                ScrollBar.vertical: ScrollBar {
                    width: 4
                    policy: devList.contentHeight > devList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: ThemeDaemon.textMuted
                    }
                    background: Item {}
                }

                delegate: Rectangle {
                    id: devRow
                    required property var modelData
                    readonly property bool isBusy: BluetoothDaemon.busyMac === modelData.mac

                    width: devList.width - 6
                    height: 46
                    radius: 10
                    color: devRow.modelData.connected
                        ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.14)
                        : (devMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill)
                    border.color: devRow.modelData.connected
                        ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.45)
                        : "transparent"
                    border.width: devRow.modelData.connected ? 1 : 0

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 10
                        }
                        spacing: 10

                        VectorIcon {
                            name: "bluetooth"
                            color: devRow.modelData.connected ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            size: 15
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: devRow.modelData.name
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                font.weight: devRow.modelData.connected ? Font.DemiBold : Font.Normal
                                color: devRow.modelData.connected ? ThemeDaemon.accent : ThemeDaemon.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: (devRow.modelData.connected ? "Connected" : (devRow.modelData.paired ? "Paired" : "Available"))
                                    + " • " + devRow.modelData.mac
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                color: devRow.modelData.connected ? ThemeDaemon.accentGreen : ThemeDaemon.textMuted
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        Text {
                            visible: devRow.isBusy
                            text: "Working..."
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            color: ThemeDaemon.accent
                        }

                        Rectangle {
                            visible: devRow.modelData.connected && !devRow.isBusy
                            width: 78
                            height: 24
                            radius: 6
                            z: 2
                            color: discMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.bgBase
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: "Disconnect"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: discMouse.containsMouse ? "#ffffff" : ThemeDaemon.textSecondary
                            }

                            MouseArea {
                                id: discMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    mouse.accepted = true;
                                    BluetoothDaemon.disconnectDevice(devRow.modelData.mac);
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: devMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton && devRow.modelData.paired) {
                                BluetoothDaemon.removeDevice(devRow.modelData.mac);
                                return;
                            }
                            if (devRow.modelData.connected) {
                                BluetoothDaemon.disconnectDevice(devRow.modelData.mac);
                            } else {
                                BluetoothDaemon.connectDevice(devRow.modelData.mac, devRow.modelData.paired);
                            }
                        }
                    }
                }
            }
        }
    }
}
