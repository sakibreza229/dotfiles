import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Dialogs
import Quickshell
import "../daemon/connectivity"
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: btPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12
    property string sendTargetMac: ""

    FileDialog {
        id: sendFileDialog
        title: "Send File via Bluetooth"
        onAccepted: {
            var path = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""));
            if (btPanel.sendTargetMac && path) {
                BluetoothDaemon.sendFile(btPanel.sendTargetMac, path);
            }
            btPanel.sendTargetMac = "";
            btPanel.open();
        }
        onRejected: {
            btPanel.sendTargetMac = "";
        }
    }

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

                // Discoverable Toggle
                Rectangle {
                    visible: BluetoothDaemon.powered
                    width: visTxt.implicitWidth + 14
                    height: 22
                    radius: 6
                    color: BluetoothDaemon.discoverable
                        ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.22)
                        : (visMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill)
                    border.color: BluetoothDaemon.discoverable ? ThemeDaemon.accent : "transparent"
                    border.width: BluetoothDaemon.discoverable ? 1 : 0
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        id: visTxt
                        anchors.centerIn: parent
                        text: BluetoothDaemon.discoverable ? "Visible" : "Hidden"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: BluetoothDaemon.discoverable ? Font.DemiBold : Font.Normal
                        color: BluetoothDaemon.discoverable ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: visMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BluetoothDaemon.toggleDiscoverable()
                    }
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
                Layout.preferredHeight: errText.implicitHeight + 14
                radius: 7
                color: Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.16)

                Text {
                    id: errText
                    anchors.centerIn: parent
                    width: parent.width - 16
                    text: BluetoothDaemon.errorMessage
                    color: ThemeDaemon.accentRed
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // Pairing Confirmation / Passkey Card
            Rectangle {
                id: pairCard
                readonly property bool needsInput: BluetoothDaemon.pendingAuthType === "pin" || BluetoothDaemon.pendingAuthType === "passkey"
                readonly property bool hasCode: BluetoothDaemon.pendingPasskey.length > 0

                visible: BluetoothDaemon.pendingAuthType.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: pairCol.implicitHeight + 20
                radius: 10
                color: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.14)
                border.color: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.55)
                border.width: 1

                onVisibleChanged: {
                    if (visible && needsInput) {
                        pinInput.text = "";
                        pinInput.forceActiveFocus();
                    }
                }

                ColumnLayout {
                    id: pairCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 10
                    }
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: BluetoothDaemon.pendingAuthType === "display"
                            ? ("Enter this code on " + BluetoothDaemon.pendingName)
                            : ("Pair with " + BluetoothDaemon.pendingName + "?")
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: pairCard.hasCode
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: BluetoothDaemon.pendingPasskey.length === 6
                            ? (BluetoothDaemon.pendingPasskey.substring(0, 3) + " " + BluetoothDaemon.pendingPasskey.substring(3))
                            : BluetoothDaemon.pendingPasskey
                        color: ThemeDaemon.accent
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 20
                        font.weight: Font.Bold
                        font.letterSpacing: 2
                    }

                    Rectangle {
                        visible: pairCard.needsInput
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 7
                        color: ThemeDaemon.bgBase
                        border.color: ThemeDaemon.border
                        border.width: 1

                        TextInput {
                            id: pinInput
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            onAccepted: BluetoothDaemon.respondPairing(true, pinInput.text)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            visible: BluetoothDaemon.pendingAuthType !== "display"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 7
                            color: rejectMouse.containsMouse ? Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.28) : ThemeDaemon.bgBase
                            border.color: ThemeDaemon.borderSoft
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Reject"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: ThemeDaemon.accentRed
                            }

                            MouseArea {
                                id: rejectMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothDaemon.respondPairing(false, "")
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 7
                            color: acceptMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent

                            Text {
                                anchors.centerIn: parent
                                text: BluetoothDaemon.pendingAuthType === "display" ? "OK" : "Pair"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: ThemeDaemon.textOnAccent
                            }

                            MouseArea {
                                id: acceptMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothDaemon.respondPairing(true, pinInput.text)
                            }
                        }
                    }
                }
            }

            // Incoming File Transfer Card (OBEX)
            Rectangle {
                visible: BluetoothDaemon.pendingFileName.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: obexCol.implicitHeight + 20
                radius: 10
                color: Qt.rgba(ThemeDaemon.accentGreen.r, ThemeDaemon.accentGreen.g, ThemeDaemon.accentGreen.b, 0.14)
                border.color: Qt.rgba(ThemeDaemon.accentGreen.r, ThemeDaemon.accentGreen.g, ThemeDaemon.accentGreen.b, 0.55)
                border.width: 1

                ColumnLayout {
                    id: obexCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 10
                    }
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: "Incoming file: " + BluetoothDaemon.pendingFileName
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideMiddle
                    }

                    Text {
                        Layout.fillWidth: true
                        text: BluetoothDaemon.pendingFileSize + "  •  Save to ~/Downloads"
                        color: ThemeDaemon.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 7
                            color: obexRejMouse.containsMouse ? Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.28) : ThemeDaemon.bgBase
                            border.color: ThemeDaemon.borderSoft
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Reject"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: ThemeDaemon.accentRed
                            }

                            MouseArea {
                                id: obexRejMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothDaemon.respondFileTransfer(false)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            radius: 7
                            color: obexAccMouse.containsMouse ? Qt.lighter(ThemeDaemon.accentGreen, 1.08) : ThemeDaemon.accentGreen

                            Text {
                                anchors.centerIn: parent
                                text: "Save"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: ThemeDaemon.textOnAccent
                            }

                            MouseArea {
                                id: obexAccMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothDaemon.respondFileTransfer(true)
                            }
                        }
                    }
                }
            }

            // Active File Transfer Progress Card
            Rectangle {
                visible: BluetoothDaemon.transferFileName.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: progCol.implicitHeight + 16
                radius: 10
                color: ThemeDaemon.bgPill
                border.color: ThemeDaemon.borderSoft
                border.width: 1

                ColumnLayout {
                    id: progCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 8
                    }
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: (BluetoothDaemon.transferDirection === "send" ? "Sending " : "Receiving ")
                                + BluetoothDaemon.transferFileName
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            elide: Text.ElideMiddle
                        }

                        Text {
                            text: BluetoothDaemon.transferPercent + "%"
                            color: ThemeDaemon.accent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 5
                        radius: 2.5
                        color: ThemeDaemon.bgTrack

                        Rectangle {
                            width: Math.max(4, parent.width * (Math.min(100, Math.max(0, BluetoothDaemon.transferPercent)) / 100.0))
                            height: parent.height
                            radius: 2.5
                            color: BluetoothDaemon.transferDirection === "send" ? ThemeDaemon.accent : ThemeDaemon.accentGreen
                            Behavior on width { NumberAnimation { duration: 150 } }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: BluetoothDaemon.transferProgressText
                        color: ThemeDaemon.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                    }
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
                                    + (devRow.modelData.battery >= 0 ? (" • " + devRow.modelData.battery + "%") : "")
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
                            visible: devRow.modelData.paired && !devRow.isBusy
                            width: 44
                            height: 24
                            radius: 6
                            z: 2
                            color: sendMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.bgBase
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: "Send"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: sendMouse.containsMouse ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                            }

                            MouseArea {
                                id: sendMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    mouse.accepted = true;
                                    btPanel.sendTargetMac = devRow.modelData.mac;
                                    btPanel.close();
                                    sendFileDialog.open();
                                }
                            }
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
