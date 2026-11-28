pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: volumeDaemon

    property int volume: 25
    property bool muted: false

    function setVolume(pct) {
        pct = Math.max(0, Math.min(100, Math.round(pct)));
        volume = pct;
        muted = false;
        var fraction = (pct / 100).toFixed(2);
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", fraction]);
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
    }

    function toggleMute() {
        muted = !muted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function stepVolume(delta) {
        setVolume(volume + delta);
    }

    Process {
        id: getVolumeProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var str = data.trim();
                volumeDaemon.muted = str.indexOf("[MUTED]") !== -1;
                var m = str.match(/Volume:\s+([0-9.]+)/);
                if (m) volumeDaemon.volume = Math.round(parseFloat(m[1]) * 100);
            }
        }
    }

    Process {
        id: volumeWatcher
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("sink") !== -1 || line.indexOf("server") !== -1) {
                    if (!getVolumeProc.running) getVolumeProc.running = true;
                }
            }
        }
    }
}
