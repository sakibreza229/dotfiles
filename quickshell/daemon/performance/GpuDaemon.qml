pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: gpuDaemon

    property int gpuPct: 0
    property string gpuDetailStr: "--"

    Process {
        id: getGpuProc
        command: [
            "sh", "-c",
            "cur=$(cat /sys/class/drm/card1/gt_act_freq_mhz 2>/dev/null || cat /sys/class/drm/card1/gt_cur_freq_mhz 2>/dev/null || echo 0); " +
            "max=$(cat /sys/class/drm/card1/gt_max_freq_mhz 2>/dev/null || echo 1300); " +
            "[ \"$max\" -gt 0 ] 2>/dev/null || max=1300; " +
            "pct=$((cur * 100 / max)); " +
            "printf '%d|%d MHz\\n' \"$pct\" \"$cur\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 2) return;
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) gpuDaemon.gpuPct = Math.max(0, Math.min(100, pct));
                gpuDaemon.gpuDetailStr = parts[1] + " (" + gpuDaemon.gpuPct + "%)";
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: {
            if (!getGpuProc.running) getGpuProc.running = true;
        }
    }
}
