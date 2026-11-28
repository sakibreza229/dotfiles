pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: micDaemon

    property bool muted: false

    function toggleMute() {
        muted = !muted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
    }

    Process {
        id: getMicProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                micDaemon.muted = data.trim().indexOf("[MUTED]") !== -1;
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
