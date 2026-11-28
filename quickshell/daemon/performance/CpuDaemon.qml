pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: cpuDaemon

    property int cpuPct: 0
    property string cpuTempStr: "--°C"
    property double prevCpuTotal: 0
    property double prevCpuIdle: 0

    Process {
        id: getCpuProc
        command: [
            "sh", "-c",
            "cpu=$(awk '/^cpu / {idle=$5+$6; total=0; for(i=2;i<=NF;i++) total+=$i; printf \"%s:%s\", total, idle; exit}' /proc/stat); " +
            "temp=$(awk '{printf \"%d°C\", $1/1000}' /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo '--°C'); " +
            "printf '%s|%s\\n' \"$cpu\" \"$temp\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 2) return;

                var cpuParts = parts[0].split(":");
                if (cpuParts.length === 2) {
                    var total = parseFloat(cpuParts[0]);
                    var idle = parseFloat(cpuParts[1]);
                    if (cpuDaemon.prevCpuTotal > 0 && total > cpuDaemon.prevCpuTotal) {
                        var dTotal = total - cpuDaemon.prevCpuTotal;
                        var dIdle = idle - cpuDaemon.prevCpuIdle;
                        cpuDaemon.cpuPct = Math.max(0, Math.min(100, Math.round(((dTotal - dIdle) / dTotal) * 100)));
                    }
                    cpuDaemon.prevCpuTotal = total;
                    cpuDaemon.prevCpuIdle = idle;
                }

                if (parts[1]) cpuDaemon.cpuTempStr = parts[1];
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: {
            if (!getCpuProc.running) getCpuProc.running = true;
        }
    }
}
