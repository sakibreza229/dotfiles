import QtQuick
import "../../daemon/performance"
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: perfWidget

    property var screenRef: null
    property real panelAnchorX: 12

    PerformancePanel {
        id: perfPanel
        screenRef: perfWidget.screenRef
        anchorX: perfWidget.panelAnchorX
        metricsModel: [
            { label: "CPU",      value: CpuDaemon.cpuPct + "%",        icon: "cpu",     color: ThemeDaemon.accent },
            { label: "CPU Temp", value: CpuDaemon.cpuTempStr,          icon: "flame",   color: ThemeDaemon.accentRed },
            { label: "GPU",      value: GpuDaemon.gpuDetailStr,        icon: "cpu",     color: ThemeDaemon.accentTertiary },
            { label: "RAM",      value: RamDaemon.ramDetailStr,        icon: "ram",     color: ThemeDaemon.accentGreen },
            { label: "Swap",     value: RamDaemon.swapDetailStr,       icon: "ram",     color: ThemeDaemon.accentSecondary },
            { label: "Storage",  value: StorageDaemon.diskDetailStr,   icon: "disk",    color: ThemeDaemon.accentYellow },
            { label: "Network",  value: NetworkDaemon.netSpeedStr,     icon: "network", color: ThemeDaemon.accentSecondary },
            { label: "Uptime",   value: UptimeDaemon.uptimeStr,        icon: "clock",   color: ThemeDaemon.accent }
        ]
    }

    readonly property bool anyHovered: perfHover.hovered || perfPanel.cardHovered

    onAnyHoveredChanged: {
        if (anyHovered) {
            closeTimer.stop();
            perfPanel.open();
        } else {
            closeTimer.restart();
        }
    }

    Timer {
        id: closeTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (!perfWidget.anyHovered) {
                perfPanel.close();
            }
        }
    }

    HoverHandler {
        id: perfHover
    }

    height: 28
    width: perfRow.implicitWidth + 12
    radius: 6
    color: ThemeDaemon.bgPill

    Row {
        id: perfRow
        anchors.centerIn: parent
        spacing: 6

        // CPU
        Row {
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter

            VectorIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "cpu"
                color: ThemeDaemon.accent
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: CpuDaemon.cpuPct + "%"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

        // RAM
        Row {
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter

            VectorIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "ram"
                color: ThemeDaemon.accent
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: RamDaemon.ramPct + "%"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

        // Storage
        Row {
            spacing: 3
            anchors.verticalCenter: parent.verticalCenter

            VectorIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "disk"
                color: ThemeDaemon.accent
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: StorageDaemon.diskPct + "%"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
    }
}
