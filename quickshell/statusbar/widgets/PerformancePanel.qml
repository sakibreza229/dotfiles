import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../daemon/performance"
import "../../daemon/theme"

PanelWindow {
    id: perfPanel

    property bool isOpen: false
    property var screenRef: null
    property real anchorX: 12
    property var metricsModel: []
    readonly property bool cardHovered: cardHover.hovered

    property var topProcesses: []

    screen: screenRef
    visible: isOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: false
    exclusiveZone: 0

    function open() {
        isOpen = true;
        if (!procPoll.running) procPoll.running = true;
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    // Top 5 processes (polls only while panel is open)
    Process {
        id: procPoll
        command: [
            "sh", "-c",
            "ps -eo comm=,%cpu= --sort=-%cpu | head -n 5 | awk '{printf \"%s|%.2f%%\\n\", $1, $2}'"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n");
                var out = [];
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    if (!line) continue;
                    var parts = line.split("|");
                    if (parts.length >= 2) {
                        out.push({ name: parts[0], cpu: parts[1] });
                    }
                }
                perfPanel.topProcesses = out;
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: perfPanel.isOpen
        onTriggered: {
            if (!procPoll.running) procPoll.running = true;
        }
    }

    // Click outside panel to close
    MouseArea {
        anchors.fill: parent
        enabled: perfPanel.isOpen
        onClicked: perfPanel.close()
    }

    // Floating System Monitor List Panel (directly below PerformanceWidget)
    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((perfPanel.width - width - 8), perfPanel.anchorX))
        width: 274
        height: listCol.implicitHeight + 24
        radius: 10
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: perfPanel.isOpen ? 1.0 : 0.0
        scale: perfPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        HoverHandler {
            id: cardHover
        }

        ColumnLayout {
            id: listCol
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // ─── RESOURCES ───────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "RESOURCES"
                    color: ThemeDaemon.accent
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.8
                }

                ResourceRow {
                    icon: "󰻠"
                    label: "CPU"
                    value: CpuDaemon.cpuPct + "% • " + CpuDaemon.cpuTempStr
                    pct: CpuDaemon.cpuPct
                }

                ResourceRow {
                    icon: "󰢮"
                    label: "GPU"
                    value: GpuDaemon.gpuDetailStr
                    pct: GpuDaemon.gpuPct
                }

                ResourceRow {
                    icon: "󰍛"
                    label: "RAM"
                    value: RamDaemon.ramDetailStr + " (" + RamDaemon.ramPct + "%)"
                    pct: RamDaemon.ramPct
                }

                ResourceRow {
                    icon: "󰾴"
                    label: "SWAP"
                    value: RamDaemon.swapDetailStr
                    pct: RamDaemon.swapPct
                }

                ResourceRow {
                    icon: "󰋊"
                    label: "Disk"
                    value: StorageDaemon.diskDetailStr + " (" + StorageDaemon.diskPct + "%)"
                    pct: StorageDaemon.diskPct
                }
            }

            // ─── NETWORK ─────────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: "NETWORK"
                    color: ThemeDaemon.accent
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.8
                }

                ResourceRow {
                    icon: "󰇚"
                    label: "Download"
                    value: NetworkDaemon.downloadStr
                    showBar: false
                }

                ResourceRow {
                    icon: "󰕒"
                    label: "Upload"
                    value: NetworkDaemon.uploadStr
                    showBar: false
                }
            }

            // ─── TOP PROCESSES ───────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: "TOP PROCESSES"
                    color: ThemeDaemon.accent
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: perfPanel.topProcesses

                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: "󰘚"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: ThemeDaemon.textSecondary
                            Layout.preferredWidth: 14
                        }

                        Text {
                            text: modelData.name
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            color: ThemeDaemon.textPrimary
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: modelData.cpu
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            color: ThemeDaemon.textSecondary
                        }
                    }
                }
            }
        }
    }

    component ResourceRow: ColumnLayout {
        property string icon: ""
        property string label: ""
        property string value: ""
        property int pct: 0
        property bool showBar: true

        Layout.fillWidth: true
        spacing: 3

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: icon
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                color: ThemeDaemon.textSecondary
                Layout.preferredWidth: 14
            }

            Text {
                text: label
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
                color: ThemeDaemon.textSecondary
                Layout.fillWidth: true
            }

            Text {
                text: value
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
                font.weight: Font.Medium
                color: ThemeDaemon.textPrimary
                elide: Text.ElideRight
                Layout.maximumWidth: 175
            }
        }

        Rectangle {
            visible: showBar
            Layout.fillWidth: true
            height: 3
            radius: 1.5
            color: ThemeDaemon.bgTrack

            Rectangle {
                height: parent.height
                radius: 1.5
                width: Math.max(0, Math.min(parent.width, parent.width * (pct / 100.0)))
                color: ThemeDaemon.accent

                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }
    }
}
