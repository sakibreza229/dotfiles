import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "../daemon/theme"

Scope {
    id: root

    property bool showPassword: false

    PolkitAgent {
        id: agent

        onIsActiveChanged: {
            if (agent.isActive) {
                root.showPassword = false;
                passwordInput.text = "";
                focusTimer.restart();
            }
        }

        onAuthenticationRequestStarted: {
            root.showPassword = false;
            passwordInput.text = "";
            focusTimer.restart();
        }
    }

    Connections {
        target: agent.flow

        function onIsResponseRequiredChanged() {
            if (agent.flow && agent.flow.isResponseRequired) {
                passwordInput.text = "";
                focusTimer.restart();
            }
        }

        function onAuthenticationFailed() {
            passwordInput.text = "";
            focusTimer.restart();
        }
    }

    Timer {
        id: focusTimer
        interval: 50
        repeat: false
        onTriggered: {
            if (dialogWindow.visible && agent.flow && agent.flow.isResponseRequired) {
                passwordInput.forceActiveFocus();
            }
        }
    }

    function submitResponse() {
        if (!agent.flow || !agent.flow.isResponseRequired) return;
        const value = passwordInput.text;
        passwordInput.text = "";
        agent.flow.submit(value);
    }

    function cancelAuth() {
        if (agent.flow) {
            agent.flow.cancelAuthenticationRequest();
        }
    }

    PanelWindow {
        id: dialogWindow

        visible: agent.isActive && agent.flow !== null
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusiveZone: 0
        focusable: visible

        WlrLayershell.namespace: "quickshell-polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: "#66000000"

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (agent.flow && agent.flow.isResponseRequired) {
                        passwordInput.forceActiveFocus();
                    }
                }
            }
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 440
            implicitHeight: cardLayout.implicitHeight + 40
            radius: 12
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.border
            border.width: 1

            Keys.onEscapePressed: root.cancelAuth()

            ColumnLayout {
                id: cardLayout
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 20
                }
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 8
                        color: "#3389b4fa"
                        border.color: "#4d89b4fa"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰌾"
                            color: ThemeDaemon.accent
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 16
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Authentication Required"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 14
                            font.bold: true
                        }

                        Text {
                            visible: text !== ""
                            text: agent.flow && agent.flow.actionId ? agent.flow.actionId : ""
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                        }
                    }

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        color: closeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cancelAuth()
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: agent.flow ? agent.flow.message : ""
                    color: ThemeDaemon.textBody
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: agent.flow !== null && agent.flow.supplementaryMessage !== ""
                    implicitHeight: suppText.implicitHeight + 14
                    radius: 8
                    color: (agent.flow && agent.flow.supplementaryIsError) ? "#33f38ba8" : "#3389b4fa"
                    border.color: (agent.flow && agent.flow.supplementaryIsError) ? "#66f38ba8" : "#6689b4fa"
                    border.width: 1

                    Text {
                        id: suppText
                        anchors {
                            fill: parent
                            margins: 7
                        }
                        text: agent.flow ? agent.flow.supplementaryMessage : ""
                        color: (agent.flow && agent.flow.supplementaryIsError) ? ThemeDaemon.accentRed : ThemeDaemon.textBody
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: agent.flow ? agent.flow.isResponseRequired : false
                    height: 40
                    radius: 8
                    color: ThemeDaemon.bgPill
                    border.color: passwordInput.activeFocus ? ThemeDaemon.accent : ThemeDaemon.border
                    border.width: 1

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 8
                        }
                        spacing: 8

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                visible: passwordInput.text === ""
                                text: (agent.flow && agent.flow.inputPrompt) ? agent.flow.inputPrompt : "Password"
                                color: ThemeDaemon.textMuted
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }

                            TextInput {
                                id: passwordInput
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                color: ThemeDaemon.textPrimary
                                selectionColor: ThemeDaemon.accent
                                selectedTextColor: "#11111b"
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 13
                                clip: true
                                echoMode: ((agent.flow && agent.flow.responseVisible) || root.showPassword)
                                    ? TextInput.Normal
                                    : TextInput.Password

                                Keys.onReturnPressed: root.submitResponse()
                                Keys.onEnterPressed: root.submitResponse()
                                Keys.onEscapePressed: root.cancelAuth()
                            }
                        }

                        Rectangle {
                            visible: !(agent.flow && agent.flow.responseVisible)
                            width: 26
                            height: 26
                            radius: 6
                            color: eyeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: root.showPassword ? "󰈈" : "󰈉"
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 14
                            }

                            MouseArea {
                                id: eyeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.showPassword = !root.showPassword;
                                    passwordInput.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 96
                        height: 34
                        radius: 8
                        color: cancelMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        border.color: ThemeDaemon.border
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: ThemeDaemon.textBody
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 12
                            font.bold: true
                        }

                        MouseArea {
                            id: cancelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.cancelAuth()
                        }
                    }

                    Rectangle {
                        readonly property bool canSubmit: agent.flow !== null && agent.flow.isResponseRequired
                        width: 120
                        height: 34
                        radius: 8
                        opacity: canSubmit ? 1.0 : 0.5
                        color: authMouse.containsMouse && canSubmit ? "#6689b4fa" : "#4089b4fa"
                        border.color: ThemeDaemon.accent
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "Authenticate"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 12
                            font.bold: true
                        }

                        MouseArea {
                            id: authMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: parent.canSubmit
                            cursorShape: parent.canSubmit ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.submitResponse()
                        }
                    }
                }
            }
        }
    }
}
