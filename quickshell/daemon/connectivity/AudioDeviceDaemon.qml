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

    Process {
        id: refreshProc
        command: [
            "sh", "-c",
            "pactl get-default-sink 2>/dev/null; " +
            "pactl get-default-source 2>/dev/null; " +
            "pactl -f json list sinks 2>/dev/null | tr -d '\\n'; echo ''; " +
            "pactl -f json list sources 2>/dev/null | tr -d '\\n'; echo ''"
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
                    var nextSinks = [];
                    for (var i = 0; i < rawSinks.length; i++) {
                        var s = rawSinks[i];
                        nextSinks.push({
                            name: s.name || "",
                            description: s.description || s.name || "Unknown Output",
                            isDefault: s.name === defSink
                        });
                    }
                    audioDeviceDaemon.sinks = nextSinks;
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
        id: deviceWatcher
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("sink") !== -1 || line.indexOf("source") !== -1 || line.indexOf("server") !== -1) {
                    refreshDelayTimer.restart();
                }
            }
        }
    }
}
