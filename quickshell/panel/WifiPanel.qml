import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../daemon/connectivity"
import "../daemon/performance"
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: wifiPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12
    property string promptSsid: ""
    property bool showPassword: false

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
        promptSsid = "";
        pwInput.text = "";
        WifiDaemon.errorMessage = "";
        isOpen = true;
        if (WifiDaemon.enabled) {
            WifiDaemon.scan();
        }
    }

    function close() {
        promptSsid = "";
        pwInput.text = "";
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function signalLevel(sig) {
        if (sig >= 65) return 3;
        if (sig >= 35) return 2;
        return 1;
    }

    MouseArea {
        anchors.fill: parent
        enabled: wifiPanel.isOpen
        onClicked: wifiPanel.close()
    }

    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((wifiPanel.width - width - 8), wifiPanel.anchorX))
        width: 340
        height: 440
        radius: 14
        color: ThemeDaemon.bgElevated
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: wifiPanel.isOpen ? 1.0 : 0.0
        scale: wifiPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: {
            if (wifiPanel.promptSsid.length > 0) {
                wifiPanel.promptSsid = "";
                pwInput.text = "";
            } else {
                wifiPanel.close();
            }
        }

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
                    name: WifiDaemon.enabled ? "wifi" : "wifi-off"
                    level: WifiDaemon.connected ? 3 : 1
                    color: WifiDaemon.enabled ? ThemeDaemon.accent : ThemeDaemon.textMuted
                    size: 16
                }

                Text {
                    text: "Wi-Fi"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: ThemeDaemon.textPrimary
                    Layout.fillWidth: true
                }

                // Scan / Refresh button
                Rectangle {
                    visible: WifiDaemon.enabled
                    width: 26
                    height: 22
                    radius: 6
                    color: scanMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: WifiDaemon.scanning ? "…" : "󰑐"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        color: WifiDaemon.scanning ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WifiDaemon.scan()
                    }
                }

                // Radio Toggle Switch
                Rectangle {
                    width: 38
                    height: 20
                    radius: 10
                    color: WifiDaemon.enabled ? ThemeDaemon.accent : ThemeDaemon.bgTrack
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: WifiDaemon.enabled ? parent.width - width - 3 : 3
                        color: ThemeDaemon.bgBase
                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WifiDaemon.toggle()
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
                        onClicked: wifiPanel.close()
                    }
                }
            }

            // Connected Network Card
            Rectangle {
                visible: WifiDaemon.enabled && WifiDaemon.connected && WifiDaemon.activeSsid.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                radius: 10
                color: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.14)
                border.color: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.45)
                border.width: 1

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 10
                    }
                    spacing: 10

                    VectorIcon {
                        name: "wifi"
                        level: 3
                        color: ThemeDaemon.accent
                        size: 16
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: WifiDaemon.activeSsid
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: ThemeDaemon.textPrimary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: "Connected  •  ↓ " + NetworkDaemon.downloadStr + "  ↑ " + NetworkDaemon.uploadStr
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 9
                            color: ThemeDaemon.accentGreen
                        }
                    }

                    Rectangle {
                        width: 78
                        height: 24
                        radius: 6
                        color: discMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.bgPill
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
                            onClicked: WifiDaemon.disconnect()
                        }
                    }
                }
            }

            // Password Prompt Box (when connecting to a new secured network)
            Rectangle {
                visible: WifiDaemon.enabled && wifiPanel.promptSsid.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: pwCol.implicitHeight + 16
                radius: 10
                color: ThemeDaemon.bgPill
                border.color: ThemeDaemon.accent
                border.width: 1

                ColumnLayout {
                    id: pwCol
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 8

                    Text {
                        text: "Password for " + wifiPanel.promptSsid
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: ThemeDaemon.textPrimary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            height: 30
                            radius: 7
                            color: ThemeDaemon.bgBase
                            border.color: pwInput.activeFocus ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                            border.width: 1

                            TextInput {
                                id: pwInput
                                anchors {
                                    fill: parent
                                    leftMargin: 10
                                    rightMargin: 28
                                }
                                verticalAlignment: TextInput.AlignVCenter
                                color: ThemeDaemon.textPrimary
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                echoMode: wifiPanel.showPassword ? TextInput.Normal : TextInput.Password
                                clip: true
                                onAccepted: {
                                    if (text.length > 0) {
                                        var s = wifiPanel.promptSsid;
                                        var p = text;
                                        wifiPanel.promptSsid = "";
                                        pwInput.text = "";
                                        WifiDaemon.connect(s, p);
                                    }
                                }

                                Text {
                                    visible: parent.text.length === 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Enter Wi-Fi password..."
                                    color: ThemeDaemon.textMuted
                                    font: parent.font
                                }
                            }

                            Text {
                                anchors {
                                    right: parent.right
                                    rightMargin: 8
                                    verticalCenter: parent.verticalCenter
                                }
                                text: wifiPanel.showPassword ? "󰈈" : "󰈉"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                color: ThemeDaemon.textMuted

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: wifiPanel.showPassword = !wifiPanel.showPassword
                                }
                            }
                        }

                        Rectangle {
                            width: 64
                            height: 30
                            radius: 7
                            color: connectBtnMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.1) : ThemeDaemon.accent

                            Text {
                                anchors.centerIn: parent
                                text: "Join"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: ThemeDaemon.textOnAccent
                            }

                            MouseArea {
                                id: connectBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var s = wifiPanel.promptSsid;
                                    var p = pwInput.text;
                                    wifiPanel.promptSsid = "";
                                    pwInput.text = "";
                                    WifiDaemon.connect(s, p);
                                }
                            }
                        }
                    }
                }
            }

            // Error Banner
            Rectangle {
                visible: WifiDaemon.errorMessage.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                radius: 7
                color: Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.16)

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 16
                    text: WifiDaemon.errorMessage
                    color: ThemeDaemon.accentRed
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // Disabled State
            Item {
                visible: !WifiDaemon.enabled
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    VectorIcon {
                        Layout.alignment: Qt.AlignHCenter
                        name: "wifi-off"
                        color: ThemeDaemon.textMuted
                        size: 28
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Wi-Fi is turned off"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        color: ThemeDaemon.textMuted
                    }
                }
            }

            // Available Networks List
            ListView {
                id: netList
                visible: WifiDaemon.enabled
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: WifiDaemon.networks

                ScrollBar.vertical: ScrollBar {
                    width: 4
                    policy: netList.contentHeight > netList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: ThemeDaemon.textMuted
                    }
                    background: Item {}
                }

                delegate: Rectangle {
                    id: netRow
                    required property var modelData
                    readonly property bool isConnecting: WifiDaemon.connectingSsid === modelData.ssid

                    width: netList.width - 6
                    height: 44
                    radius: 10
                    color: netMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 10
                        }
                        spacing: 10

                        VectorIcon {
                            name: "wifi"
                            level: wifiPanel.signalLevel(netRow.modelData.signal)
                            color: netRow.modelData.inUse ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            size: 15
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: netRow.modelData.ssid
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                font.weight: netRow.modelData.inUse ? Font.DemiBold : Font.Normal
                                color: netRow.modelData.inUse ? ThemeDaemon.accent : ThemeDaemon.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: (netRow.modelData.secured ? netRow.modelData.security : "Open")
                                    + (netRow.modelData.saved ? " • Saved" : "")
                                    + " • " + netRow.modelData.signal + "%"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                color: ThemeDaemon.textMuted
                            }
                        }

                        Text {
                            visible: netRow.modelData.secured && !netRow.modelData.inUse && !netRow.isConnecting
                            text: "󰌾"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: netRow.modelData.saved ? ThemeDaemon.accentGreen : ThemeDaemon.textMuted
                        }

                        Text {
                            visible: netRow.isConnecting
                            text: "Connecting..."
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            color: ThemeDaemon.accent
                        }
                    }

                    MouseArea {
                        id: netMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton && netRow.modelData.saved) {
                                WifiDaemon.forget(netRow.modelData.ssid);
                                return;
                            }
                            if (netRow.modelData.inUse) return;
                            if (!netRow.modelData.secured || netRow.modelData.saved) {
                                wifiPanel.promptSsid = "";
                                WifiDaemon.connect(netRow.modelData.ssid, "");
                            } else {
                                wifiPanel.promptSsid = netRow.modelData.ssid;
                                pwInput.text = "";
                                pwInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }
    }
}
