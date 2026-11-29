pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../daemon/theme"

Scope {
    id: colorPickerTool

    property bool isOpen: false
    property string pickedHex: ""
    property string lastCopied: ""

    // Derived color formats from hex
    readonly property color pickedColor: pickedHex.length === 7 ? pickedHex : "transparent"

    readonly property string rgbString: {
        if (pickedHex.length !== 7) return ""
        var c = Qt.color(pickedHex)
        return "rgb(%1, %2, %3)".arg(Math.round(c.r * 255)).arg(Math.round(c.g * 255)).arg(Math.round(c.b * 255))
    }

    readonly property string hslString: {
        if (pickedHex.length !== 7) return ""
        var c = Qt.color(pickedHex)
        var r = c.r, g = c.g, b = c.b
        var max = Math.max(r, g, b), min = Math.min(r, g, b)
        var l = (max + min) / 2
        var h = 0, s = 0
        if (max !== min) {
            var d = max - min
            s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
            switch(max) {
                case r: h = ((g - b) / d + (g < b ? 6 : 0)) / 6; break
                case g: h = ((b - r) / d + 2) / 6; break
                case b: h = ((r - g) / d + 4) / 6; break
            }
        }
        return "hsl(%1°, %2%, %3%)".arg(Math.round(h * 360)).arg(Math.round(s * 100)).arg(Math.round(l * 100))
    }

    // Pick — launches hyprpicker, reads result via stdout
    function pick() {
        pickerProc.running = false
        pickerProc.running = true
    }

    function copyToClipboard(text) {
        if (!text || text.length === 0) return
        var b64 = Qt.btoa(unescape(encodeURIComponent(text)))
        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s' '" + b64 + "' | base64 -d | wl-copy"
        ])
        ClipboardTool.addEntry({ type: "text", value: text })
        lastCopied = text
        copyIndicatorTimer.restart()
        Quickshell.execDetached([
            "notify-send",
            "-a", "Color Picker",
            "Color Copied",
            text + " copied to clipboard"
        ])
    }

    function open() {
        isOpen = true
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isOpen) {
            isOpen = false
        } else {
            // Launch picker immediately, panel opens when color is returned
            pick()
        }
    }

    // hyprpicker process — no autocopy so we control the result ourselves
    Process {
        id: pickerProc
        command: ["sh", "-c", "hyprpicker -f hex -b </dev/null"]
        running: false

        stdout: SplitParser {
            onRead: data => {
                var m = data.match(/#[0-9A-Fa-f]{6}/)
                if (m) {
                    colorPickerTool.pickedHex = m[0]
                    colorPickerTool.isOpen = true
                }
            }
        }
    }

    // Auto-clear copy indicator
    Timer {
        id: copyIndicatorTimer
        interval: 2000
        repeat: false
        onTriggered: colorPickerTool.lastCopied = ""
    }

    // IPC: allow external trigger
    IpcHandler {
        target: "colorpicker"
        function toggle(): void { colorPickerTool.toggle() }
        function pick(): void { colorPickerTool.pick() }
        function close(): void { colorPickerTool.close() }
    }

    // The panel
    PanelWindow {
        id: panel

        visible: colorPickerTool.isOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: colorPickerTool.isOpen
        exclusiveZone: 0

        // Click outside to close
        MouseArea {
            anchors.fill: parent
            enabled: colorPickerTool.isOpen
            onClicked: colorPickerTool.close()
        }

        Rectangle {
            id: panelBg
            anchors.centerIn: parent
            width: 320
            height: contentCol.implicitHeight + 32
            radius: 16
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.border
            border.width: 1

            // Absorb clicks inside the panel so backdrop doesn't close it
            MouseArea {
                anchors.fill: parent
                z: -1
            }

            // Drop shadow via border glow
            Rectangle {
                anchors.fill: parent
                anchors.margins: -1
                radius: parent.radius + 1
                color: "transparent"
                border.color: Qt.rgba(0, 0, 0, 0.4)
                border.width: 1
                z: -1
            }

            ColumnLayout {
                id: contentCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 16
                    topMargin: 16
                }
                spacing: 12

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Color Picker"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: ThemeDaemon.textPrimary
                        Layout.fillWidth: true
                    }

                    // Pick again button
                    Rectangle {
                        width: 28
                        height: 20
                        radius: 5
                        color: pickAgainMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰁌"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: ThemeDaemon.accent
                        }

                        MouseArea {
                            id: pickAgainMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                colorPickerTool.isOpen = false
                                colorPickerTool.pick()
                            }
                        }
                    }

                    // Close button
                    Rectangle {
                        width: 20
                        height: 20
                        radius: 5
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
                            onClicked: colorPickerTool.isOpen = false
                        }
                    }
                }

                // Color swatch — large preview
                Rectangle {
                    Layout.fillWidth: true
                    height: 72
                    radius: 10
                    color: colorPickerTool.pickedColor
                    border.color: Qt.rgba(0, 0, 0, 0.2)
                    border.width: 1

                    // Checkerboard for transparency fallback
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        visible: colorPickerTool.pickedHex.length !== 7

                        Text {
                            anchors.centerIn: parent
                            text: "Pick a color to begin"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: ThemeDaemon.textMuted
                        }
                    }
                }

                // Format rows — click any to copy
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    visible: colorPickerTool.pickedHex.length === 7

                    // HEX row
                    FormatRow {
                        label: "HEX"
                        value: colorPickerTool.pickedHex
                        onCopyRequested: colorPickerTool.copyToClipboard(colorPickerTool.pickedHex)
                    }

                    // RGB row
                    FormatRow {
                        label: "RGB"
                        value: colorPickerTool.rgbString
                        onCopyRequested: colorPickerTool.copyToClipboard(colorPickerTool.rgbString)
                    }

                    // HSL row
                    FormatRow {
                        label: "HSL"
                        value: colorPickerTool.hslString
                        onCopyRequested: colorPickerTool.copyToClipboard(colorPickerTool.hslString)
                    }
                }

                // Copy indicator
                Rectangle {
                    Layout.fillWidth: true
                    height: 24
                    radius: 6
                    color: ThemeDaemon.bgPill
                    visible: colorPickerTool.lastCopied.length > 0

                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "✓ Copied: " + colorPickerTool.lastCopied
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        color: ThemeDaemon.accentGreen
                        elide: Text.ElideRight
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }

    // Inline helper component for each format row
    component FormatRow: Rectangle {
        id: formatRowBg
        signal copyRequested()
        property string label: ""
        property string value: ""

        Layout.fillWidth: true
        height: 32
        radius: 7
        color: rowMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

        Behavior on color { ColorAnimation { duration: 100 } }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 10
                rightMargin: 10
            }
            spacing: 8

            // Label badge
            Rectangle {
                width: 36
                height: 18
                radius: 4
                color: ThemeDaemon.bgTrack

                Text {
                    anchors.centerIn: parent
                    text: formatRowBg.label
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    color: ThemeDaemon.textMuted
                }
            }

            Text {
                text: formatRowBg.value
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                color: ThemeDaemon.textBody
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            // Copy icon
            Text {
                text: "󰆏"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                color: rowMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textMuted

                Behavior on color { ColorAnimation { duration: 100 } }
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: formatRowBg.copyRequested()
        }
    }
}
