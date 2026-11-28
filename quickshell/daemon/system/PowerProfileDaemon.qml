pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: profileDaemon

    property string activeProfile: "balanced"

    function setProfile(profileId) {
        activeProfile = profileId;
        Quickshell.execDetached(["powerprofilesctl", "set", profileId]);
    }

    Process {
        id: getProfileProc
        command: ["sh", "-c", "powerprofilesctl get 2>/dev/null || echo balanced"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var p = data.trim();
                if (p.length > 0) profileDaemon.activeProfile = p;
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getProfileProc.running) getProfileProc.running = true;
        }
    }
}
