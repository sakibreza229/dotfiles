pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: btDaemon

    property bool powered: false
    property bool connected: false
    property bool scanning: false
    property string busyMac: ""
    property string errorMessage: ""
    property var devices: []

    function toggle() {
        var next = !powered;
        powered = next;
        if (!next) {
            connected = false;
            scanning = false;
            devices = [];
            Quickshell.execDetached(["bluetoothctl", "power", "off"]);
        } else {
            Quickshell.execDetached([
                "sh", "-c",
                "rfkill unblock bluetooth 2>/dev/null || true; bluetoothctl power on"
            ]);
            delayedRefreshTimer.restart();
        }
    }

    function refreshDevices() {
        if (!powered || listProc.running) return;
        listProc.running = true;
    }

    function startScan() {
        if (!powered) return;
        refreshDevices();
        if (scanProc.running) return;
        scanning = true;
        errorMessage = "";
        scanProc.running = true;
    }

    function connectDevice(mac, isPaired) {
        if (!mac || actionProc.running) return;
        busyMac = mac;
        errorMessage = "";
        var cmd = isPaired
            ? ("bluetoothctl connect '" + mac + "'")
            : ("bluetoothctl pair '" + mac + "' && bluetoothctl trust '" + mac + "' && bluetoothctl connect '" + mac + "'");
        actionProc.command = ["sh", "-c", cmd];
        actionProc.running = true;
    }

    function disconnectDevice(mac) {
        if (!mac || actionProc.running) return;
        busyMac = mac;
        errorMessage = "";
        actionProc.command = ["bluetoothctl", "disconnect", mac];
        actionProc.running = true;
    }

    function removeDevice(mac) {
        if (!mac || actionProc.running) return;
        busyMac = mac;
        errorMessage = "";
        actionProc.command = ["bluetoothctl", "remove", mac];
        actionProc.running = true;
    }

    Timer {
        id: delayedRefreshTimer
        interval: 800
        repeat: false
        onTriggered: {
            if (!getBtProc.running) getBtProc.running = true;
            btDaemon.refreshDevices();
        }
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

    Process {
        id: listProc
        command: [
            "sh", "-c",
            "bluetoothctl devices Connected 2>/dev/null | sed 's/^Device /C|/'; " +
            "bluetoothctl devices Paired 2>/dev/null | sed 's/^Device /P|/'; " +
            "bluetoothctl devices 2>/dev/null | sed 's/^Device /A|/'"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n");
                var byMac = {};
                var order = [];

                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    if (line.length < 4) continue;
                    var tag = line.charAt(0);
                    var rest = line.substring(2).trim();
                    var sp = rest.indexOf(" ");
                    if (sp === -1) continue;
                    var mac = rest.substring(0, sp).trim();
                    var name = rest.substring(sp + 1).trim();
                    if (!mac || !name) continue;

                    if (!byMac[mac]) {
                        byMac[mac] = {
                            mac: mac,
                            name: name,
                            connected: false,
                            paired: false
                        };
                        order.push(mac);
                    }
                    if (tag === "C") {
                        byMac[mac].connected = true;
                        byMac[mac].paired = true;
                    } else if (tag === "P") {
                        byMac[mac].paired = true;
                    }
                }

                var list = [];
                for (var j = 0; j < order.length; j++) {
                    list.push(byMac[order[j]]);
                }
                list.sort(function(a, b) {
                    if (a.connected !== b.connected) return a.connected ? -1 : 1;
                    if (a.paired !== b.paired) return a.paired ? -1 : 1;
                    return a.name.localeCompare(b.name);
                });
                btDaemon.devices = list;
            }
        }
    }

    Process {
        id: scanProc
        command: ["bluetoothctl", "--timeout", "5", "scan", "on"]
        running: false
        onExited: (code, status) => {
            btDaemon.scanning = false;
            btDaemon.refreshDevices();
        }
    }

    Process {
        id: actionProc
        running: false
        onExited: (code, status) => {
            btDaemon.busyMac = "";
            if (code !== 0) {
                btDaemon.errorMessage = "Bluetooth action failed. Make sure device is in range.";
            } else {
                btDaemon.errorMessage = "";
            }
            if (!getBtProc.running) getBtProc.running = true;
            btDaemon.refreshDevices();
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
