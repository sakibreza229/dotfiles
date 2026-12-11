import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../daemon/theme"
import "../tools"

PanelWindow {
    id: textPanel

    visible: ScreenshotTool.ocrOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusiveZone: 0
    focusable: ScreenshotTool.ocrOpen

    WlrLayershell.namespace: "quickshell-ocr-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ScreenshotTool.ocrOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property bool exportMenuOpen: false

    onVisibleChanged: {
        if (!visible) exportMenuOpen = false;
    }

    MouseArea {
        anchors.fill: parent
        enabled: ScreenshotTool.ocrOpen
        onClicked: {
            textPanel.exportMenuOpen = false;
            ScreenshotTool.ocrOpen = false;
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 480
        height: 360
        radius: 16
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: ScreenshotTool.ocrOpen ? 1.0 : 0.0
        scale: ScreenshotTool.ocrOpen ? 1.0 : 0.95
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }
        Keys.onEscapePressed: ScreenshotTool.ocrOpen = false

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "󰊄"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    color: ThemeDaemon.accent
                }

                Text {
                    Layout.fillWidth: true
                    text: "Extracted Text"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    width: 26
                    height: 26
                    radius: 8
                    color: closeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: closeMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textSecondary
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ScreenshotTool.ocrOpen = false
                    }
                }
            }

            // Scrollable / Editable Text Area
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 10
                color: ThemeDaemon.bgPill
                border.color: ThemeDaemon.borderSoft
                border.width: 1
                clip: true

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 8

                    TextArea {
                        id: ocrEdit
                        text: ScreenshotTool.ocrText
                        onTextChanged: ScreenshotTool.ocrText = text
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        color: ThemeDaemon.textPrimary
                        selectionColor: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.35)
                        selectedTextColor: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        background: Item {}

                        // Suppress default right-click Cut/Copy/Paste context menu; keyboard shortcuts remain active
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            onPressed: mouse => mouse.accepted = true
                        }
                    }
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: ocrEdit.text.length + " chars  •  Copied to clipboard"
                    color: ThemeDaemon.textMuted
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                }

                // Export Dropdown Button (.txt / .md)
                Rectangle {
                    id: exportBtn
                    height: 30
                    width: exportRow.implicitWidth + 18
                    radius: 8
                    color: (exportMouse.containsMouse || textPanel.exportMenuOpen) ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: textPanel.exportMenuOpen ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                    border.width: 1

                    RowLayout {
                        id: exportRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: "󰈇"
                            color: ThemeDaemon.accentSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                        Text {
                            text: "Export ▾"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: exportMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: textPanel.exportMenuOpen = !textPanel.exportMenuOpen
                    }
                }

                Rectangle {
                    height: 30
                    width: copyRow.implicitWidth + 20
                    radius: 8
                    color: copyMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent

                    RowLayout {
                        id: copyRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: "󰆏"
                            color: ThemeDaemon.textOnAccent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                        Text {
                            text: "Copy"
                            color: ThemeDaemon.textOnAccent
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }

                    MouseArea {
                        id: copyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ScreenshotTool.copyText(ocrEdit.text);
                            ScreenshotTool.ocrOpen = false;
                        }
                    }
                }
            }
        }

        // Export format dropdown (opens above Export button)
        Rectangle {
            visible: textPanel.exportMenuOpen
            z: 10
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 96
            anchors.bottomMargin: 54
            width: 168
            height: exportCol.implicitHeight + 10
            radius: 10
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.border
            border.width: 1

            ColumnLayout {
                id: exportCol
                anchors.fill: parent
                anchors.margins: 5
                spacing: 4

                Rectangle {
                    Layout.fillWidth: true
                    height: 30
                    radius: 7
                    color: txtOptMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰈙"
                            color: ThemeDaemon.accent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Text (.txt)"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: txtOptMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            textPanel.exportMenuOpen = false;
                            ScreenshotTool.exportText(ocrEdit.text, "txt");
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 30
                    radius: 7
                    color: mdOptMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰍔"
                            color: ThemeDaemon.accentSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Markdown (.md)"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: mdOptMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            textPanel.exportMenuOpen = false;
                            ScreenshotTool.exportText(ocrEdit.text, "md");
                        }
                    }
                }
            }
        }
    }
}
