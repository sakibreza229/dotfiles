pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../daemon/theme"

Scope {
    id: recorderTool

    property bool isOpen: false
    property bool isRecording: false
    property int elapsedSeconds: 0
    property string captureMode: "screen"   // "screen" | "region"
    property string audioMode: "system"     // "none" | "system" | "mic" | "both"
    property int fps: 60
    property string saveDir: "/home/sr/Videos"
    property string _currentFile: ""

    readonly property string formattedTime: {
        var mins = Math.floor(elapsedSeconds / 60)
        var secs = elapsedSeconds % 60
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs
    }

    function open() {
        isOpen = true
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isRecording) {
            stopRecording()
        } else if (isOpen) {
            close()
        } else {
            open()
        }
    }

    function startRecording() {
        if (isRecording) return
        isOpen = false
        startDelayTimer.restart()
    }

    function stopRecording() {
        if (!isRecording) return
        Quickshell.execDetached(["killall", "-INT", "gpu-screen-recorder"])
    }

    Timer {
        id: elapsedTimer
        interval: 1000
        repeat: true
        onTriggered: recorderTool.elapsedSeconds += 1
    }

    // Small delay lets the options panel close before slurp/recording begins
    Timer {
        id: startDelayTimer
        interval: 180
        repeat: false
        onTriggered: {
            var dir = recorderTool.saveDir
            var audioFlag = ""
            if (recorderTool.audioMode === "system") {
                audioFlag = " -a default_output"
            } else if (recorderTool.audioMode === "mic") {
                audioFlag = " -a default_input"
            } else if (recorderTool.audioMode === "both") {
                audioFlag = " -a 'default_output|default_input'"
            }

            var script = "mkdir -p '" + dir + "' && "
            if (recorderTool.captureMode === "region") {
                script +=
                    "reg=$(slurp -f '%wx%h+%x+%y' </dev/null) || exit 0; " +
                    "[ -n \"$reg\" ] || exit 0; " +
                    "f='" + dir + "/recording-'$(date +%Y%m%d-%H%M%S)'.mp4'; " +
                    "printf 'STARTED|%s\\n' \"$f\"; " +
                    "exec gpu-screen-recorder -w region -region \"$reg\" -f " + recorderTool.fps + audioFlag + " -fallback-cpu-encoding yes -o \"$f\" </dev/null >/dev/null 2>&1"
            } else {
                script +=
                    "mon=$(hyprctl monitors -j 2>/dev/null | grep -m1 '\"name\"' | cut -d'\"' -f4); " +
                    "[ -n \"$mon\" ] || mon='eDP-1'; " +
                    "f='" + dir + "/recording-'$(date +%Y%m%d-%H%M%S)'.mp4'; " +
                    "printf 'STARTED|%s\\n' \"$f\"; " +
                    "exec gpu-screen-recorder -w \"$mon\" -f " + recorderTool.fps + audioFlag + " -fallback-cpu-encoding yes -o \"$f\" </dev/null >/dev/null 2>&1"
            }

            recProc.running = false
            recProc.command = ["sh", "-c", script]
            recProc.running = true
        }
    }

    Process {
        id: recProc
        running: false

        stdout: SplitParser {
            onRead: line => {
                var trimmed = line.trim()
                if (trimmed.startsWith("STARTED|")) {
                    recorderTool._currentFile = trimmed.substring(8)
                    recorderTool.elapsedSeconds = 0
                    recorderTool.isRecording = true
                    elapsedTimer.start()
                    Quickshell.execDetached([
                        "notify-send",
                        "-a", "Screen Recorder",
                        "Recording Started",
                        (recorderTool.captureMode === "region" ? "Region" : "Full screen") + " (" + recorderTool.fps + " fps)"
                    ])
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            var wasRecording = recorderTool.isRecording
            var savedFile = recorderTool._currentFile
            recorderTool.isRecording = false
            recorderTool._currentFile = ""
            elapsedTimer.stop()

            if (wasRecording && savedFile.length > 0) {
                var escaped = savedFile.replace(/'/g, "'\\''")
                Quickshell.execDetached([
                    "sh", "-c",
                    "[ -s '" + escaped + "' ] && notify-send -a 'Screen Recorder' 'Recording Saved' \"Saved $(basename '" + escaped + "')\""
                ])
            }
        }
    }

    IpcHandler {
        target: "recorder"
        function toggle(): void { recorderTool.toggle() }
        function open(): void { recorderTool.open() }
        function close(): void { recorderTool.close() }
        function start(): void { recorderTool.startRecording() }
        function stop(): void { recorderTool.stopRecording() }
    }

    PanelWindow {
        id: panel

        visible: recorderTool.isOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: recorderTool.isOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: recorderTool.isOpen
            onClicked: recorderTool.close()
        }

        Rectangle {
            id: panelBg
            anchors.centerIn: parent
            width: 340
            height: contentCol.implicitHeight + 32
            radius: 16
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.border
            border.width: 1

            MouseArea {
                anchors.fill: parent
                z: -1
            }

            ColumnLayout {
                id: contentCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 16
                }
                spacing: 14

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Screen Recorder"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: ThemeDaemon.textPrimary
                        Layout.fillWidth: true
                    }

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
                            onClicked: recorderTool.close()
                        }
                    }
                }

                // Capture Mode
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "CAPTURE"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: ThemeDaemon.textMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        OptionPill {
                            label: "Full Screen"
                            active: recorderTool.captureMode === "screen"
                            onSelected: recorderTool.captureMode = "screen"
                        }

                        OptionPill {
                            label: "Select Region"
                            active: recorderTool.captureMode === "region"
                            onSelected: recorderTool.captureMode = "region"
                        }
                    }
                }

                // Audio Source
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "AUDIO"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: ThemeDaemon.textMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        OptionPill {
                            label: "None"
                            active: recorderTool.audioMode === "none"
                            onSelected: recorderTool.audioMode = "none"
                        }

                        OptionPill {
                            label: "System"
                            active: recorderTool.audioMode === "system"
                            onSelected: recorderTool.audioMode = "system"
                        }

                        OptionPill {
                            label: "Mic"
                            active: recorderTool.audioMode === "mic"
                            onSelected: recorderTool.audioMode = "mic"
                        }

                        OptionPill {
                            label: "Both"
                            active: recorderTool.audioMode === "both"
                            onSelected: recorderTool.audioMode = "both"
                        }
                    }
                }

                // Frame Rate
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "FRAME RATE"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: ThemeDaemon.textMuted
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        OptionPill {
                            label: "30 fps"
                            active: recorderTool.fps === 30
                            onSelected: recorderTool.fps = 30
                        }

                        OptionPill {
                            label: "60 fps"
                            active: recorderTool.fps === 60
                            onSelected: recorderTool.fps = 60
                        }
                    }
                }

                // Start Button
                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 9
                    color: startMouse.containsMouse ? Qt.lighter(ThemeDaemon.accentRed, 1.1) : ThemeDaemon.accentRed

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: "#ffffff"
                        }

                        Text {
                            text: "Start Recording"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: "#ffffff"
                        }
                    }

                    MouseArea {
                        id: startMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: recorderTool.startRecording()
                    }
                }
            }
        }
    }

    component OptionPill: Rectangle {
        id: pillRoot
        signal selected()
        property string label: ""
        property bool active: false

        Layout.fillWidth: true
        height: 28
        radius: 7
        color: active ? ThemeDaemon.accent : (pillMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill)

        Behavior on color { ColorAnimation { duration: 100 } }

        Text {
            anchors.centerIn: parent
            text: pillRoot.label
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
            font.weight: pillRoot.active ? Font.DemiBold : Font.Normal
            color: pillRoot.active ? ThemeDaemon.bgBase : ThemeDaemon.textBody
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pillRoot.selected()
        }
    }
}
