pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: uptimeDaemon

    property string uptimeStr: "--"

    Process {
        id: getUptimeProc
        command: [
            "sh", "-c",
            "awk '{s=int($1); h=int(s/3600); m=int((s%3600)/60); printf \"%dh %dm\\n\", h, m}' /proc/uptime"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var s = data.trim();
                if (s.length > 0) uptimeDaemon.uptimeStr = s;
            }
        }
    }

    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: {
            if (!getUptimeProc.running) getUptimeProc.running = true;
        }
    }
}
