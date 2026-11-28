import QtQuick
import Quickshell.Io

Rectangle {
    id: perfWidget

    property var screenRef: null
    property string wallpaperSource: ""
    property real panelAnchorX: 12

    property int cpuPct: 0
    property int ramPct: 0
    property int diskPct: 0
    property string netSpeedStr: "↓0K ↑0K"
    property string cpuTempStr: "--°C"
    property string ramDetailStr: "--"
    property string diskDetailStr: "--"
    property string uptimeStr: "--"

    property double prevCpuTotal: 0
    property double prevCpuIdle: 0
    property double prevNetRx: -1
    property double prevNetTx: -1
    property double prevNetTime: 0

    function formatNetRate(bytesPerSec) {
        if (bytesPerSec >= 1048576) {
            return (bytesPerSec / 1048576).toFixed(1) + "M";
        }
        return Math.round(bytesPerSec / 1024) + "K";
    }

    Process {
        id: getPerfProc
        command: [
            "sh", "-c",
            "cpu=$(awk '/^cpu / {idle=$5+$6; total=0; for(i=2;i<=NF;i++) total+=$i; printf \"%s:%s\", total, idle; exit}' /proc/stat); " +
            "mem=$(awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {printf \"%d:%.1f/%.1fG\", (t-a)*100/t, (t-a)/1048576, t/1048576}' /proc/meminfo); " +
            "disk=$(df -BG / | awk 'NR==2 {gsub(/G/,\"\",$3); gsub(/G/,\"\",$2); gsub(/%/,\"\",$5); printf \"%s:%s/%sG\", $5, $3, $2}'); " +
            "net=$(awk 'NR>2 && $1 !~ /^lo:/ {rx+=$2; tx+=$10} END {printf \"%s:%s\", rx, tx}' /proc/net/dev); " +
            "temp=$(awk '{printf \"%d°C\", $1/1000}' /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo '--°C'); " +
            "up=$(awk '{s=int($1); h=int(s/3600); m=int((s%3600)/60); printf \"%dh %dm\", h, m}' /proc/uptime); " +
            "printf '%s|%s|%s|%s|%s|%s\\n' \"$cpu\" \"$mem\" \"$disk\" \"$net\" \"$temp\" \"$up\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 6) return;

                var cpuParts = parts[0].split(":");
                if (cpuParts.length === 2) {
                    var total = parseFloat(cpuParts[0]);
                    var idle = parseFloat(cpuParts[1]);
                    if (perfWidget.prevCpuTotal > 0 && total > perfWidget.prevCpuTotal) {
                        var dTotal = total - perfWidget.prevCpuTotal;
                        var dIdle = idle - perfWidget.prevCpuIdle;
                        perfWidget.cpuPct = Math.max(0, Math.min(100, Math.round(((dTotal - dIdle) / dTotal) * 100)));
                    }
                    perfWidget.prevCpuTotal = total;
                    perfWidget.prevCpuIdle = idle;
                }

                var memParts = parts[1].split(":");
                if (memParts.length === 2) {
                    var mem = parseInt(memParts[0]);
                    if (!isNaN(mem)) perfWidget.ramPct = Math.max(0, Math.min(100, mem));
                    perfWidget.ramDetailStr = memParts[1];
                }

                var diskParts = parts[2].split(":");
                if (diskParts.length === 2) {
                    var disk = parseInt(diskParts[0]);
                    if (!isNaN(disk)) perfWidget.diskPct = Math.max(0, Math.min(100, disk));
                    perfWidget.diskDetailStr = diskParts[1];
                }

                var netParts = parts[3].split(":");
                if (netParts.length === 2) {
                    var rx = parseFloat(netParts[0]);
                    var tx = parseFloat(netParts[1]);
                    var now = Date.now();
                    if (perfWidget.prevNetRx >= 0 && now > perfWidget.prevNetTime) {
                        var dt = (now - perfWidget.prevNetTime) / 1000.0;
                        var rxRate = Math.max(0, (rx - perfWidget.prevNetRx) / dt);
                        var txRate = Math.max(0, (tx - perfWidget.prevNetTx) / dt);
                        perfWidget.netSpeedStr = "↓" + perfWidget.formatNetRate(rxRate) + " ↑" + perfWidget.formatNetRate(txRate);
                    }
                    perfWidget.prevNetRx = rx;
                    perfWidget.prevNetTx = tx;
                    perfWidget.prevNetTime = now;
                }

                if (parts[4]) perfWidget.cpuTempStr = parts[4];
                if (parts[5]) perfWidget.uptimeStr = parts[5];
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: {
            if (!getPerfProc.running) {
                getPerfProc.running = true;
            }
        }
    }

    PerformancePanel {
        id: perfPanel
        screenRef: perfWidget.screenRef
        wallpaperSource: perfWidget.wallpaperSource
        anchorX: perfWidget.panelAnchorX
        metricsModel: [
            { label: "Network",  value: perfWidget.netSpeedStr,   icon: "network", color: "#cba6f7" },
            { label: "CPU Temp", value: perfWidget.cpuTempStr,    icon: "flame",   color: "#f38ba8" },
            { label: "Memory",   value: perfWidget.ramDetailStr,  icon: "ram",     color: "#a6e3a1" },
            { label: "Storage",  value: perfWidget.diskDetailStr, icon: "disk",    color: "#f9e2af" },
            { label: "Uptime",   value: perfWidget.uptimeStr,     icon: "clock",   color: "#89b4fa" }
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
                text: perfWidget.cpuPct + "%"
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
                text: perfWidget.ramPct + "%"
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
                text: perfWidget.diskPct + "%"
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
