pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: networkDaemon

    property string netSpeedStr: "↓0K ↑0K"
    property string downloadStr: "0K/s"
    property string uploadStr: "0K/s"
    property double prevNetRx: -1
    property double prevNetTx: -1
    property double prevNetTime: 0

    function formatRate(bytesPerSec) {
        if (bytesPerSec >= 1048576) {
            return (bytesPerSec / 1048576).toFixed(1) + "M";
        }
        return Math.round(bytesPerSec / 1024) + "K";
    }

    Process {
        id: getNetProc
        command: [
            "sh", "-c",
            "awk 'NR>2 && $1 !~ /^lo:/ {rx+=$2; tx+=$10} END {printf \"%s:%s\\n\", rx, tx}' /proc/net/dev"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split(":");
                if (parts.length < 2) return;
                var rx = parseFloat(parts[0]);
                var tx = parseFloat(parts[1]);
                var now = Date.now();
                if (networkDaemon.prevNetRx >= 0 && now > networkDaemon.prevNetTime) {
                    var dt = (now - networkDaemon.prevNetTime) / 1000.0;
                    var rxRate = Math.max(0, (rx - networkDaemon.prevNetRx) / dt);
                    var txRate = Math.max(0, (tx - networkDaemon.prevNetTx) / dt);
                    var dl = networkDaemon.formatRate(rxRate);
                    var ul = networkDaemon.formatRate(txRate);
                    networkDaemon.downloadStr = dl + "/s";
                    networkDaemon.uploadStr = ul + "/s";
                    networkDaemon.netSpeedStr = "↓" + dl + " ↑" + ul;
                }
                networkDaemon.prevNetRx = rx;
                networkDaemon.prevNetTx = tx;
                networkDaemon.prevNetTime = now;
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: {
            if (!getNetProc.running) getNetProc.running = true;
        }
    }
}
