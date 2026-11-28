pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: wifiDaemon

    property bool enabled: true
    property bool connected: false

    function toggle() {
        var next = !enabled;
        enabled = next;
        if (!next) connected = false;
        Quickshell.execDetached(["nmcli", "radio", "wifi", next ? "on" : "off"]);
    }

    Process {
        id: getWifiProc
        command: [
            "sh", "-c",
            "radio=$(nmcli radio wifi 2>/dev/null || echo disabled); " +
            "state=$(nmcli -t -f TYPE,STATE device 2>/dev/null | grep -m1 '^wifi:' | cut -d: -f2); " +
            "printf '%s|%s\\n' \"$radio\" \"$state\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length >= 2) {
                    wifiDaemon.enabled = (parts[0] === "enabled");
                    wifiDaemon.connected = (parts[1] === "connected");
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getWifiProc.running) getWifiProc.running = true;
        }
    }
}
