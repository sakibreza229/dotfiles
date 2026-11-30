pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: ramDaemon

    property int ramPct: 0
    property string ramDetailStr: "--"
    property int swapPct: 0
    property string swapDetailStr: "--"

    Process {
        id: getRamProc
        command: [
            "sh", "-c",
            "awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} /SwapTotal:/ {st=$2} /SwapFree:/ {sf=$2} END {sp=(st>0)?(st-sf)*100/st:0; printf \"%d|%.1f/%.1fG|%d|%.1f/%.1fG\\n\", (t-a)*100/t, (t-a)/1048576, t/1048576, sp, (st-sf)/1048576, st/1048576}' /proc/meminfo"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 2) return;
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) ramDaemon.ramPct = Math.max(0, Math.min(100, pct));
                ramDaemon.ramDetailStr = parts[1];
                if (parts.length >= 4) {
                    var spct = parseInt(parts[2]);
                    if (!isNaN(spct)) ramDaemon.swapPct = Math.max(0, Math.min(100, spct));
                    ramDaemon.swapDetailStr = parts[3] + " (" + ramDaemon.swapPct + "%)";
                }
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: {
            if (!getRamProc.running) getRamProc.running = true;
        }
    }
}
