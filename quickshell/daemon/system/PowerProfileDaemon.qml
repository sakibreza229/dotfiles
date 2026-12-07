pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: profileDaemon

    property string activeProfile: "balanced"

    function setProfile(profileId) {
        if (!profileId) return;
        setProfileProc.prevProfile = activeProfile;
        setProfileProc.targetProfile = profileId;
        activeProfile = profileId;
        if (setProfileProc.running) {
            setProfileProc.running = false;
        }
        setProfileProc.command = [
            "sh", "-c",
            "if ! command -v powerprofilesctl >/dev/null 2>&1; then " +
            "  notify-send -u critical -a 'Power Profile' 'Power Profile Unavailable' 'powerprofilesctl is not installed (sudo pacman -S power-profiles-daemon)'; " +
            "  exit 127; " +
            "fi; " +
            "err=$(powerprofilesctl set \"$1\" 2>&1); rc=$?; " +
            "if [ $rc -ne 0 ]; then " +
            "  case \"$err\" in " +
            "    *ServiceUnknown*|*NameHasNoOwner*|*'not active'*|*'Failed to activate'*) " +
            "      notify-send -u critical -a 'Power Profile' 'Power Profile Service Inactive' 'power-profiles-daemon.service is not running (sudo systemctl enable --now power-profiles-daemon)';; " +
            "    *) " +
            "      msg=${err:-Failed to switch power profile to $1}; " +
            "      notify-send -u critical -a 'Power Profile' 'Power Profile Failed' \"$msg\";; " +
            "  esac; " +
            "  exit $rc; " +
            "fi",
            "sh", profileId
        ];
        setProfileProc.running = true;
    }

    Process {
        id: setProfileProc
        property string prevProfile: "balanced"
        property string targetProfile: ""
        running: false
        onExited: (code, status) => {
            if (code !== 0) {
                profileDaemon.activeProfile = prevProfile;
            }
            if (!getProfileProc.running) getProfileProc.running = true;
        }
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
