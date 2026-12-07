pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: btDaemon

    property bool powered: false
    property bool connected: false
    property bool discoverable: false
    property bool scanning: false
    property string busyMac: ""
    property string errorMessage: ""
    property var devices: []

    property string pendingAuthType: ""   // "" | "confirm" | "authorize" | "display" | "pin" | "passkey"
    property string pendingMac: ""
    property string pendingName: ""
    property string pendingPasskey: ""

    property string pendingFileName: ""
    property string pendingFileSize: ""

    property string transferDirection: "" // "" | "receive" | "send"
    property string transferFileName: ""
    property int transferPercent: 0
    property string transferProgressText: ""

    readonly property string _agentScript: Qt.resolvedUrl("bt-agent.py").toString().replace(/^file:\/\//, "")

    function clearPendingAuth() {
        pendingAuthType = "";
        pendingMac = "";
        pendingName = "";
        pendingPasskey = "";
    }

    function clearPendingFile() {
        pendingFileName = "";
        pendingFileSize = "";
    }

    function clearTransferProgress() {
        transferDirection = "";
        transferFileName = "";
        transferPercent = 0;
        transferProgressText = "";
    }

    function respondFileTransfer(accept) {
        if (agentProc.running && pendingFileName !== "") {
            agentProc.write(accept ? "OBEX_ACCEPT\n" : "OBEX_REJECT\n");
        }
        clearPendingFile();
    }

    function sendFile(mac, filepath) {
        if (!mac || !filepath) return;
        errorMessage = "";
        if (!agentProc.running) {
            agentProc.running = true;
            errorMessage = "Starting Bluetooth agent, please try again.";
            return;
        }
        agentProc.write("OBEX_SEND|" + mac + "|" + filepath + "\n");
    }

    function toggleDiscoverable() {
        if (!powered) return;
        var next = !discoverable;
        discoverable = next;
        if (agentProc.running) {
            agentProc.write("DISCOVERABLE|" + (next ? "1" : "0") + "\n");
        } else {
            Quickshell.execDetached(["bluetoothctl", "discoverable", next ? "on" : "off"]);
        }
    }

    function respondPairing(accept, inputValue) {
        var kind = pendingAuthType;
        if (!agentProc.running || kind === "") {
            clearPendingAuth();
            return;
        }
        if (kind === "display") {
            clearPendingAuth();
            return;
        }
        if (!accept) {
            agentProc.write("REJECT\n");
        } else if (kind === "pin") {
            agentProc.write("PIN:" + (inputValue || "") + "\n");
        } else if (kind === "passkey") {
            agentProc.write("PASSKEY:" + (inputValue || "") + "\n");
        } else {
            agentProc.write("ACCEPT\n");
        }
        clearPendingAuth();
    }

    function toggle() {
        var next = !powered;
        powered = next;
        if (!next) {
            connected = false;
            discoverable = false;
            scanning = false;
            busyMac = "";
            clearPendingAuth();
            clearPendingFile();
            clearTransferProgress();
            devices = [];
            Quickshell.execDetached(["bluetoothctl", "power", "off"]);
        } else {
            Quickshell.execDetached([
                "sh", "-c",
                "rfkill unblock bluetooth 2>/dev/null || true; bluetoothctl power on && bluetoothctl pairable on"
            ]);
            delayedRefreshTimer.restart();
        }
    }

    function refreshDevices() {
        if (!powered) return;
        if (agentProc.running) {
            agentProc.write("SNAPSHOT\n");
        } else if (!listProc.running) {
            listProc.running = true;
        }
    }

    function startScan() {
        if (!powered) return;
        refreshDevices();
        if (scanProc.running) return;
        scanning = true;
        errorMessage = "";
        Quickshell.execDetached(["bluetoothctl", "pairable", "on"]);
        scanProc.running = true;
    }

    function connectDevice(mac, isPaired) {
        if (!mac || busyMac !== "" || actionProc.running) return;
        busyMac = mac;
        errorMessage = "";
        if (!agentProc.running) {
            agentProc.running = true;
            busyMac = "";
            errorMessage = "Starting Bluetooth agent, please try again.";
            return;
        }
        agentProc.write((isPaired ? "CONNECT|" : "PAIR|") + mac + "\n");
    }

    function disconnectDevice(mac) {
        if (!mac || busyMac !== "" || actionProc.running) return;
        busyMac = mac;
        errorMessage = "";
        actionProc.command = ["bluetoothctl", "disconnect", mac];
        actionProc.running = true;
    }

    function removeDevice(mac) {
        if (!mac || busyMac !== "" || actionProc.running) return;
        busyMac = mac;
        errorMessage = "";
        actionProc.command = ["bluetoothctl", "remove", mac];
        actionProc.running = true;
    }

    Timer {
        id: agentRestartTimer
        interval: 2000
        repeat: false
        onTriggered: {
            if (!agentProc.running) agentProc.running = true;
        }
    }

    Process {
        id: agentProc
        command: ["python3", "-u", btDaemon._agentScript]
        running: true
        stdinEnabled: true

        stdout: SplitParser {
            onRead: line => {
                var trimmed = line.trim();
                if (!trimmed) return;
                var parts = trimmed.split("|");
                var kind = parts[0];

                if (kind === "ADAPTER" && parts.length >= 4) {
                    btDaemon.powered = (parts[1] === "1");
                    btDaemon.connected = (parts[2] === "1");
                    btDaemon.discoverable = (parts[3] === "1");
                } else if (kind === "DEVICES" && parts.length >= 2) {
                    try {
                        var parsed = JSON.parse(parts.slice(1).join("|"));
                        if (Array.isArray(parsed)) btDaemon.devices = parsed;
                    } catch (e) {}
                } else if (kind === "CONFIRM" && parts.length >= 4) {
                    btDaemon.pendingAuthType = "confirm";
                    btDaemon.pendingMac = parts[1];
                    btDaemon.pendingName = parts[2];
                    btDaemon.pendingPasskey = parts[3];
                    Quickshell.execDetached([
                        "notify-send", "-a", "Bluetooth",
                        "Pairing Request",
                        parts[2] + " — Passkey: " + parts[3] + "\nOpen Bluetooth panel to confirm"
                    ]);
                } else if (kind === "AUTHORIZE" && parts.length >= 3) {
                    btDaemon.pendingAuthType = "authorize";
                    btDaemon.pendingMac = parts[1];
                    btDaemon.pendingName = parts[2];
                    btDaemon.pendingPasskey = "";
                    Quickshell.execDetached([
                        "notify-send", "-a", "Bluetooth",
                        "Pairing Request",
                        parts[2] + " wants to pair\nOpen Bluetooth panel to confirm"
                    ]);
                } else if (kind === "DISPLAY" && parts.length >= 4) {
                    btDaemon.pendingAuthType = "display";
                    btDaemon.pendingMac = parts[1];
                    btDaemon.pendingName = parts[2];
                    btDaemon.pendingPasskey = parts[3];
                } else if (kind === "PIN" && parts.length >= 3) {
                    btDaemon.pendingAuthType = "pin";
                    btDaemon.pendingMac = parts[1];
                    btDaemon.pendingName = parts[2];
                    btDaemon.pendingPasskey = "";
                } else if (kind === "PASSKEY" && parts.length >= 3) {
                    btDaemon.pendingAuthType = "passkey";
                    btDaemon.pendingMac = parts[1];
                    btDaemon.pendingName = parts[2];
                    btDaemon.pendingPasskey = "";
                } else if (kind === "CANCEL") {
                    btDaemon.clearPendingAuth();
                } else if (kind === "OBEX_PUSH" && parts.length >= 3) {
                    btDaemon.pendingFileName = parts[1];
                    btDaemon.pendingFileSize = parts[2];
                    Quickshell.execDetached([
                        "notify-send", "-a", "Bluetooth",
                        "Incoming File",
                        parts[1] + " (" + parts[2] + ")\nOpen Bluetooth panel to accept"
                    ]);
                } else if (kind === "OBEX_CANCEL") {
                    btDaemon.clearPendingFile();
                } else if (kind === "OBEX_PROGRESS" && parts.length >= 6) {
                    btDaemon.transferDirection = parts[1];
                    btDaemon.transferFileName = parts[2];
                    btDaemon.transferPercent = parseInt(parts[3], 10) || 0;
                    btDaemon.transferProgressText = parts[4] + " / " + parts[5];
                } else if (kind === "OBEX_DONE" && parts.length >= 3) {
                    btDaemon.clearTransferProgress();
                    Quickshell.execDetached([
                        "notify-send", "-a", "Bluetooth",
                        "File Received",
                        parts[1] + " saved to ~/Downloads"
                    ]);
                } else if (kind === "OBEX_SENT" && parts.length >= 2) {
                    btDaemon.clearTransferProgress();
                    Quickshell.execDetached([
                        "notify-send", "-a", "Bluetooth",
                        "File Sent",
                        parts[1] + " sent successfully"
                    ]);
                } else if (kind === "OBEX_ERR" && parts.length >= 2) {
                    btDaemon.clearTransferProgress();
                    var errDetail = parts.length >= 3 ? parts.slice(2).join("|") : "Transfer failed";
                    btDaemon.errorMessage = parts[1] + ": " + errDetail;
                } else if (kind === "PAIRED") {
                    btDaemon.clearPendingAuth();
                    btDaemon.refreshDevices();
                } else if (kind === "ACTION_OK") {
                    btDaemon.busyMac = "";
                    btDaemon.errorMessage = "";
                    btDaemon.clearPendingAuth();
                    btDaemon.refreshDevices();
                } else if (kind === "PAIRED_ONLY") {
                    btDaemon.busyMac = "";
                    btDaemon.clearPendingAuth();
                    btDaemon.errorMessage = "Paired! Tap Connect again or connect from your device.";
                    btDaemon.refreshDevices();
                } else if (kind === "ACTION_ERR") {
                    btDaemon.busyMac = "";
                    btDaemon.clearPendingAuth();
                    var detail = parts.length >= 3 ? parts.slice(2).join("|") : "";
                    btDaemon.errorMessage = detail.length > 0 ? detail : "Bluetooth action failed.";
                    btDaemon.refreshDevices();
                }
            }
        }

        onExited: {
            btDaemon.clearPendingAuth();
            btDaemon.clearPendingFile();
            btDaemon.clearTransferProgress();
            if (btDaemon.busyMac !== "") {
                btDaemon.busyMac = "";
                btDaemon.errorMessage = "Bluetooth agent restarted. Please try again.";
            }
            agentRestartTimer.restart();
        }
    }

    Timer {
        id: delayedRefreshTimer
        interval: 800
        repeat: false
        onTriggered: btDaemon.refreshDevices()
    }

    Process {
        id: getBtProc
        command: [
            "sh", "-c",
            "pow=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2; exit}'); " +
            "conn=$(bluetoothctl devices Connected 2>/dev/null | head -n1); " +
            "printf '%s|%s\\n' \"$pow\" \"${conn:+yes}\""
        ]
        running: false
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
                            paired: false,
                            battery: -1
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
            btDaemon.refreshDevices();
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (agentProc.running) {
                agentProc.write("SNAPSHOT\n");
            } else if (!getBtProc.running) {
                getBtProc.running = true;
            }
        }
    }
}
