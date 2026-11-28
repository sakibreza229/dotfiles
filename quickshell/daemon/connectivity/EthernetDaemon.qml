pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: ethernetDaemon

    property bool connected: false
    property string device: ""

    Process {
        id: getEthProc
        command: [
            "sh", "-c",
            "nmcli -t -f TYPE,STATE,DEVICE device 2>/dev/null | grep '^ethernet:' | head -n1"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split(":");
                if (parts.length >= 3) {
                    ethernetDaemon.device = parts[2];
                    ethernetDaemon.connected = (parts[1] === "connected");
                } else {
                    ethernetDaemon.connected = false;
                    ethernetDaemon.device = "";
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: getEthProc.running = true
    }
}
