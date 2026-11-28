import QtQuick
import "../../daemon/performance"

Rectangle {
    id: perfWidget

    property var screenRef: null
    property real panelAnchorX: 12

    PerformancePanel {
        id: perfPanel
        screenRef: perfWidget.screenRef
        anchorX: perfWidget.panelAnchorX
        metricsModel: [
            { label: "Network",  value: NetworkDaemon.netSpeedStr,     icon: "network", color: "#cba6f7" },
            { label: "CPU Temp", value: CpuDaemon.cpuTempStr,          icon: "flame",   color: "#f38ba8" },
            { label: "Memory",   value: RamDaemon.ramDetailStr,        icon: "ram",     color: "#a6e3a1" },
            { label: "Storage",  value: StorageDaemon.diskDetailStr,   icon: "disk",    color: "#f9e2af" },
            { label: "Uptime",   value: UptimeDaemon.uptimeStr,        icon: "clock",   color: "#89b4fa" }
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
    color: "#4d1e1e2e"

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
                color: "#89b4fa"
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: CpuDaemon.cpuPct + "%"
                color: "#ffffff"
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
                color: "#a6e3a1"
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: RamDaemon.ramPct + "%"
                color: "#ffffff"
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
                color: "#f9e2af"
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: StorageDaemon.diskPct + "%"
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        // Down Chevron Indicator (visual cue for hover-expandable PerformancePanel)
        Rectangle {
            width: 18
            height: 18
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: perfPanel.isOpen ? "#80313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: perfPanel.isOpen ? "chevron-up" : "chevron-down"
                color: perfPanel.isOpen ? "#89b4fa" : "#a6adc8"
                size: 12
            }
        }
    }
}
