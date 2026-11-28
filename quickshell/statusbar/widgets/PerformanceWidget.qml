import QtQuick
import "../../daemon/performance"
import "../../daemon/theme"

Rectangle {
    id: perfWidget

    property var screenRef: null
    property real panelAnchorX: 12

    PerformancePanel {
        id: perfPanel
        screenRef: perfWidget.screenRef
        anchorX: perfWidget.panelAnchorX
        metricsModel: [
            { label: "Network",  value: NetworkDaemon.netSpeedStr,     icon: "network", color: ThemeDaemon.accentSecondary },
            { label: "CPU Temp", value: CpuDaemon.cpuTempStr,          icon: "flame",   color: ThemeDaemon.accentRed },
            { label: "Memory",   value: RamDaemon.ramDetailStr,        icon: "ram",     color: ThemeDaemon.accentGreen },
            { label: "Storage",  value: StorageDaemon.diskDetailStr,   icon: "disk",    color: ThemeDaemon.accentYellow },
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
                color: ThemeDaemon.accentGreen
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
                color: ThemeDaemon.accentYellow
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
            id: perfChevronBtn
            width: perfHover.hovered ? 24 : 18
            height: perfHover.hovered ? 22 : 18
            radius: 5
            anchors.verticalCenter: parent.verticalCenter
            color: perfPanel.isOpen ? ThemeDaemon.bgHover : (perfHover.hovered ? ThemeDaemon.bgHoverSoft : "transparent")

            Behavior on color { ColorAnimation { duration: 100 } }
            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

            VectorIcon {
                anchors.centerIn: parent
                name: perfPanel.isOpen ? "chevron-up" : "chevron-down"
                color: perfPanel.isOpen ? ThemeDaemon.accent : (perfHover.hovered ? ThemeDaemon.textBody : ThemeDaemon.textSecondary)
                size: perfHover.hovered ? 13 : 12

                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on size { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }
        }
    }
}
