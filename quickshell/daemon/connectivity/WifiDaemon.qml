pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: wifiDaemon

    property bool enabled: true
    property bool connected: false
    property string activeSsid: ""
    property bool scanning: false
    property string connectingSsid: ""
    property string errorMessage: ""
    property var networks: []
    property var savedSsids: ({})

    function toggle() {
        var next = !enabled;
        enabled = next;
        if (!next) {
            connected = false;
            activeSsid = "";
            networks = [];
        }
        Quickshell.execDetached(["nmcli", "radio", "wifi", next ? "on" : "off"]);
        if (next) {
            delayedScanTimer.restart();
        }
    }

    function scan() {
        if (!enabled || scanProc.running) return;
        scanning = true;
        errorMessage = "";
        savedProc.running = false;
        savedProc.running = true;
        scanProc.running = true;
    }

    function connect(ssid, password) {
        if (!ssid || connectProc.running) return;
        connectingSsid = ssid;
        errorMessage = "";
        var args = ["nmcli", "device", "wifi", "connect", ssid];
        if (password && password.length > 0) {
            args.push("password");
            args.push(password);
        }
        connectProc.command = args;
        connectProc.running = true;
    }

    function disconnect() {
        if (!connected) return;
        Quickshell.execDetached([
            "sh", "-c",
            "dev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2==\"wifi\"{print $1; exit}'); [ -n \"$dev\" ] && nmcli device disconnect \"$dev\""
        ]);
        connected = false;
        activeSsid = "";
        delayedScanTimer.restart();
    }

    function forget(ssid) {
        if (!ssid) return;
        Quickshell.execDetached(["nmcli", "connection", "delete", "id", ssid]);
        delayedScanTimer.restart();
    }

    Timer {
        id: delayedScanTimer
        interval: 900
        repeat: false
        onTriggered: {
            if (!getWifiProc.running) getWifiProc.running = true;
            wifiDaemon.scan();
        }
    }

    Process {
        id: getWifiProc
        command: [
            "sh", "-c",
            "radio=$(nmcli radio wifi 2>/dev/null || echo disabled); " +
            "state=$(nmcli -t -f TYPE,STATE device 2>/dev/null | grep -m1 '^wifi:' | cut -d: -f2); " +
            "ssid=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep -m1 '^yes:' | cut -d: -f2-); " +
            "printf '%s|%s|%s\\n' \"$radio\" \"$state\" \"$ssid\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length >= 2) {
                    wifiDaemon.enabled = (parts[0] === "enabled");
                    wifiDaemon.connected = (parts[1] === "connected");
                    wifiDaemon.activeSsid = parts.length >= 3 ? parts[2] : "";
                }
            }
        }
    }

    Process {
        id: savedProc
        command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print $1}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var map = {};
                var lines = text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var name = lines[i].trim();
                    if (name.length > 0) map[name] = true;
                }
                wifiDaemon.savedSsids = map;
            }
        }
    }

    Process {
        id: scanProc
        command: [
            "sh", "-c",
            "out=$(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan auto 2>/dev/null); " +
            "[ -n \"$out\" ] || out=$(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null); " +
            "printf '%s\\n' \"$out\""
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                wifiDaemon.scanning = false;
                var lines = text.split("\n");
                var bySsid = {};
                var list = [];
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i];
                    if (!line || line.trim().length === 0) continue;
                    // V4-safe split on unescaped ':'
                    var parts = line.replace(/\\:/g, "\x00").split(":");
                    if (parts.length < 4) continue;
                    var inUse = parts[0].trim() === "*";
                    var ssid = parts[1].replace(/\x00/g, ":").trim();
                    var signal = parseInt(parts[2]) || 0;
                    var security = parts.slice(3).join(":").replace(/\x00/g, ":").trim();
                    if (ssid.length === 0) continue;

                    if (bySsid[ssid]) {
                        if (inUse) bySsid[ssid].inUse = true;
                        if (signal > bySsid[ssid].signal) bySsid[ssid].signal = signal;
                        continue;
                    }
                    var item = {
                        ssid: ssid,
                        signal: signal,
                        security: security,
                        secured: security.length > 0 && security !== "--",
                        inUse: inUse,
                        saved: !!wifiDaemon.savedSsids[ssid]
                    };
                    bySsid[ssid] = item;
                    list.push(item);
                }

                list.sort(function(a, b) {
                    if (a.inUse !== b.inUse) return a.inUse ? -1 : 1;
                    if (a.saved !== b.saved) return a.saved ? -1 : 1;
                    return b.signal - a.signal;
                });
                wifiDaemon.networks = list;
            }
        }
        onExited: (code, status) => {
            wifiDaemon.scanning = false;
        }
    }

    Process {
        id: connectProc
        running: false
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0 && wifiDaemon.errorMessage.length === 0) {
                    wifiDaemon._lastStderr = text.trim();
                }
            }
        }
        onExited: (code, status) => {
            var target = wifiDaemon.connectingSsid;
            wifiDaemon.connectingSsid = "";
            if (code !== 0) {
                wifiDaemon.errorMessage = "Failed to connect to " + target + ". Check password and try again.";
            } else {
                wifiDaemon.errorMessage = "";
            }
            if (!getWifiProc.running) getWifiProc.running = true;
            wifiDaemon.scan();
        }
    }

    property string _lastStderr: ""

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getWifiProc.running) getWifiProc.running = true;
        }
    }
}
