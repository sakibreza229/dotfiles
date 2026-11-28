import QtQuick
import Quickshell.Io

Rectangle {
    id: perfWidget

    property bool expanded: false
    signal toggleRequested()
    property int cpuPct: 0
    property int ramPct: 0
    property int diskPct: 0
    property string netSpeedStr: "↓0K ↑0K"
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
            "mem=$(awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {printf \"%d\", (t-a)*100/t}' /proc/meminfo); " +
            "disk=$(df -P / | awk 'NR==2 {gsub(/%/,\"\",$5); print $5}'); " +
            "net=$(awk 'NR>2 && $1 !~ /^lo:/ {rx+=$2; tx+=$10} END {printf \"%s:%s\", rx, tx}' /proc/net/dev); " +
            "printf '%s|%s|%s|%s\\n' \"$cpu\" \"$mem\" \"$disk\" \"$net\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 4) return;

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

                var mem = parseInt(parts[1]);
                if (!isNaN(mem)) perfWidget.ramPct = Math.max(0, Math.min(100, mem));

                var disk = parseInt(parts[2]);
                if (!isNaN(disk)) perfWidget.diskPct = Math.max(0, Math.min(100, disk));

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

    height: 28
    width: perfRow.implicitWidth + 12
    radius: 6
    color: "#4d1e1e2e"

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    HoverHandler {
        id: perfHover
    }

    Row {
        id: perfRow
        anchors.centerIn: parent
        spacing: 6

        // Chevron Toggle Button
        Rectangle {
            width: 18
            height: 18
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: perfChevronMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: perfWidget.expanded ? "chevron-right" : "chevron-left"
                color: "#a6adc8"
                size: 12
            }

            MouseArea {
                id: perfChevronMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: perfWidget.toggleRequested()
            }
        }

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

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: perfWidget.expanded
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

        // Network Speed (visible when expanded)
        Row {
            spacing: 3
            visible: perfWidget.expanded
            anchors.verticalCenter: parent.verticalCenter

            VectorIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "network"
                color: "#cba6f7"
                size: 13
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: perfWidget.netSpeedStr
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
    }
}
