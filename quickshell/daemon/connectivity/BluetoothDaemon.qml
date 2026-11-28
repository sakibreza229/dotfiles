pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: btDaemon

    property bool powered: false
    property bool connected: false

    function toggle() {
        var next = !powered;
        powered = next;
        if (!next) connected = false;
        Quickshell.execDetached(["bluetoothctl", "power", next ? "on" : "off"]);
    }

    Process {
        id: getBtProc
        command: [
            "sh", "-c",
            "pow=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2; exit}'); " +
            "conn=$(bluetoothctl devices Connected 2>/dev/null | head -n1); " +
            "printf '%s|%s\\n' \"$pow\" \"${conn:+yes}\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length >= 2) {
                    btDaemon.powered = (parts[0] === "yes");
                    btDaemon.connected = (parts[1] === "yes");
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getBtProc.running) getBtProc.running = true;
        }
    }
}
