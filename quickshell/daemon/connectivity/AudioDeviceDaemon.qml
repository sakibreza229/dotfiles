pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: audioDeviceDaemon

    property var sinks: []
    property var sources: []
    property string defaultSink: ""
    property string defaultSource: ""
    readonly property string _autoMuteScript: Qt.resolvedUrl("disable-automute.py").toString().replace(/^file:\/\//, "")

    function disableAutoMute() {
        if (!autoMuteProc.running) {
            autoMuteProc.running = true;
        }
    }

    function refresh() {
        if (!refreshProc.running) {
            refreshProc.running = true;
        }
    }

    function setDefaultSink(name) {
        if (!name) return;
        defaultSink = name;
        Quickshell.execDetached(["pactl", "set-default-sink", name]);
        refreshDelayTimer.restart();
    }

    function selectOutput(item) {
        if (!item) return;
        if (item.name && item.name.length > 0) {
            setDefaultSink(item.name);
            return;
        }
        if (item.cardName && item.profileName) {
            var py = "import json, subprocess, sys, time\n" +
                "card, profile, hint = sys.argv[1], sys.argv[2], sys.argv[3].lower()\n" +
                "subprocess.run(['pactl', 'set-card-profile', card, profile], check=False)\n" +
                "card_suffix = card.split('.', 1)[-1]\n" +
                "for _ in range(12):\n" +
                "    time.sleep(0.1)\n" +
                "    sinks = json.loads(subprocess.check_output(['pactl', '-f', 'json', 'list', 'sinks'], text=True))\n" +
                "    for s in sinks:\n" +
                "        name = s.get('name', '')\n" +
                "        ap = str(s.get('active_port', '')).lower()\n" +
                "        desc = s.get('description', '').lower()\n" +
                "        if card_suffix in name and (hint in ap or hint in name.lower() or hint in desc):\n" +
                "            subprocess.run(['pactl', 'set-default-sink', name], check=False)\n" +
                "            sys.exit(0)\n";
            Quickshell.execDetached(["python3", "-c", py, item.cardName, item.profileName, item.portHint || ""]);
            disableAutoMute();
            refreshDelayTimer.restart();
        }
    }

    function setDefaultSource(name) {
        if (!name) return;
        defaultSource = name;
        Quickshell.execDetached(["pactl", "set-default-source", name]);
        refreshDelayTimer.restart();
    }

    Timer {
        id: refreshDelayTimer
        interval: 150
        repeat: false
        onTriggered: audioDeviceDaemon.refresh()
    }

    function _formatOutputLabel(rawDesc, portDesc) {
        var label = portDesc || rawDesc || "Unknown Output";
        if (label.indexOf("HDMI / DisplayPort") === 0) {
            return label.replace(" Output", "");
        }
        if (rawDesc && rawDesc.indexOf("500 Series Chipset Family") !== -1 && portDesc) {
            return portDesc + " (HD Audio)";
        }
        return rawDesc || label;
    }

    function _pickProfileForPort(portProfiles, cardProfiles) {
        if (!portProfiles || !cardProfiles) return "";
        var fallback = "";
        for (var i = 0; i < portProfiles.length; i++) {
            var pName = portProfiles[i];
            if (pName === "off" || pName === "pro-audio") continue;
            var pObj = cardProfiles[pName];
            if (pObj && pObj.available === false) continue;
            if (pName.indexOf("HiFi") === 0) return pName;
            if (!fallback) fallback = pName;
        }
        return fallback;
    }

    Process {
        id: refreshProc
        command: [
            "sh", "-c",
            "pactl get-default-sink 2>/dev/null; " +
            "pactl get-default-source 2>/dev/null; " +
            "pactl -f json list sinks 2>/dev/null | tr -d '\\n'; echo ''; " +
            "pactl -f json list sources 2>/dev/null | tr -d '\\n'; echo ''; " +
            "pactl -f json list cards 2>/dev/null | tr -d '\\n'; echo ''"
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n");
                var defSink = (lines[0] || "").trim();
                var defSource = (lines[1] || "").trim();
                audioDeviceDaemon.defaultSink = defSink;
                audioDeviceDaemon.defaultSource = defSource;

                try {
                    var rawSinks = JSON.parse((lines[2] || "[]").trim() || "[]");
                    var rawCards = JSON.parse((lines[4] || "[]").trim() || "[]");
                    var primaryOutputs = [];
                    var hdmiOutputs = [];

                    for (var i = 0; i < rawSinks.length; i++) {
                        var s = rawSinks[i];
                        var sName = s.name || "";
                        var activePort = s.active_port || "";
                        var portDesc = "";
                        var ports = s.ports || [];
                        for (var p = 0; p < ports.length; p++) {
                            if (ports[p].name === activePort) {
                                portDesc = ports[p].description || "";
                                break;
                            }
                        }
                        var isHdmi = activePort.indexOf("HDMI") !== -1 || sName.indexOf("HDMI") !== -1;
                        var entry = {
                            name: sName,
                            description: audioDeviceDaemon._formatOutputLabel(s.description || sName, portDesc),
                            isDefault: sName === defSink,
                            cardName: "",
                            profileName: "",
                            portHint: ""
                        };
                        if (isHdmi) hdmiOutputs.push(entry);
                        else primaryOutputs.push(entry);
                    }

                    // Include switchable card output ports (e.g. Speaker <-> Headphones) not in active profile
                    for (var cIdx = 0; cIdx < rawCards.length; cIdx++) {
                        var card = rawCards[cIdx];
                        var cardName = card.name || "";
                        var activeProfile = card.active_profile || "";
                        var cardDesc = (card.properties && card.properties["device.description"]) || "";
                        var cardPorts = card.ports || {};
                        var cardProfiles = card.profiles || {};
                        var portKeys = Object.keys(cardPorts);
                        for (var k = 0; k < portKeys.length; k++) {
                            var portKey = portKeys[k];
                            var port = cardPorts[portKey];
                            if (!port || portKey.indexOf("[Out]") !== 0) continue;
                            if (port.type === "HDMI") continue;
                            var pProfiles = port.profiles || [];
                            if (pProfiles.indexOf(activeProfile) !== -1) continue;
                            var targetProfile = audioDeviceDaemon._pickProfileForPort(pProfiles, cardProfiles);
                            if (!targetProfile) continue;
                            var pDesc = port.description || portKey.replace(/^\[Out\]\s*/, "");
                            primaryOutputs.push({
                                name: "",
                                description: audioDeviceDaemon._formatOutputLabel(cardDesc + " " + pDesc, pDesc),
                                isDefault: false,
                                cardName: cardName,
                                profileName: targetProfile,
                                portHint: pDesc
                            });
                        }
                    }

                    audioDeviceDaemon.sinks = primaryOutputs.concat(hdmiOutputs);
                } catch (e) {}

                try {
                    var rawSources = JSON.parse((lines[3] || "[]").trim() || "[]");
                    var nextSources = [];
                    for (var j = 0; j < rawSources.length; j++) {
                        var src = rawSources[j];
                        var srcName = src.name || "";
                        if (srcName.endsWith(".monitor")) continue;
                        nextSources.push({
                            name: srcName,
                            description: src.description || srcName || "Unknown Input",
                            isDefault: srcName === defSource
                        });
                    }
                    audioDeviceDaemon.sources = nextSources;
                } catch (e) {}
            }
        }
    }

    Process {
        id: autoMuteProc
        command: ["python3", audioDeviceDaemon._autoMuteScript]
        running: true
    }

    Process {
        id: deviceWatcher
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("card") !== -1) {
                    audioDeviceDaemon.disableAutoMute();
                }
                if (line.indexOf("sink") !== -1 || line.indexOf("source") !== -1 || line.indexOf("card") !== -1 || line.indexOf("server") !== -1) {
                    refreshDelayTimer.restart();
                }
            }
        }
    }
}
