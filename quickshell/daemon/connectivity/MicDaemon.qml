pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: micDaemon

    property int volume: 100
    property bool muted: false

    function setVolume(pct) {
        pct = Math.max(0, Math.min(100, Math.round(pct)));
        volume = pct;
        muted = false;
        var fraction = (pct / 100).toFixed(2);
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SOURCE@", fraction]);
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "0"]);
    }

    function toggleMute() {
        muted = !muted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
    }

    function stepVolume(delta) {
        setVolume(volume + delta);
    }

    Process {
        id: getMicProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var str = data.trim();
                micDaemon.muted = str.indexOf("[MUTED]") !== -1;
                var m = str.match(/Volume:\s+([0-9.]+)/);
                if (m) micDaemon.volume = Math.round(parseFloat(m[1]) * 100);
            }
        }
    }

    Process {
        id: micWatcher
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("source") !== -1 || line.indexOf("server") !== -1) {
                    if (!getMicProc.running) getMicProc.running = true;
                }
            }
        }
    }
}
