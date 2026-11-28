pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: ramDaemon

    property int ramPct: 0
    property string ramDetailStr: "--"

    Process {
        id: getRamProc
        command: [
            "sh", "-c",
            "awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {printf \"%d|%.1f/%.1fG\\n\", (t-a)*100/t, (t-a)/1048576, t/1048576}' /proc/meminfo"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 2) return;
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) ramDaemon.ramPct = Math.max(0, Math.min(100, pct));
                ramDaemon.ramDetailStr = parts[1];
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
