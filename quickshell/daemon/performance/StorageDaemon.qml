pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: storageDaemon

    property int diskPct: 0
    property string diskDetailStr: "--"

    Process {
        id: getDiskProc
        command: [
            "sh", "-c",
            "df -BG / | awk 'NR==2 {gsub(/G/,\"\",$3); gsub(/G/,\"\",$2); gsub(/%/,\"\",$5); printf \"%s|%s/%sG\\n\", $5, $3, $2}'"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length < 2) return;
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) storageDaemon.diskPct = Math.max(0, Math.min(100, pct));
                storageDaemon.diskDetailStr = parts[1];
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getDiskProc.running) getDiskProc.running = true;
        }
    }
}
