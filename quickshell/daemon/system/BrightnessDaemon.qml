pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: brightnessDaemon

    property int brightness: 50
    property int maxBrightness: 96000
    property string backlightDevice: "intel_backlight"

    function setBrightness(pct) {
        pct = Math.max(1, Math.min(100, Math.round(pct)));
        brightness = pct;
        var raw = Math.round((pct / 100) * maxBrightness);
        Quickshell.execDetached([
            "busctl", "call", "org.freedesktop.login1",
            "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session", "SetBrightness",
            "ssu", "backlight", backlightDevice, String(raw)
        ]);
    }

    function stepBrightness(delta) {
        setBrightness(brightness + delta);
    }

    Process {
        id: getMaxProc
        command: ["cat", "/sys/class/backlight/" + brightnessDaemon.backlightDevice + "/max_brightness"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim());
                if (!isNaN(v) && v > 0) brightnessDaemon.maxBrightness = v;
            }
        }
    }

    Process {
        id: getProc
        command: ["cat", "/sys/class/backlight/" + brightnessDaemon.backlightDevice + "/brightness"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim());
                if (!isNaN(v)) brightnessDaemon.brightness = Math.round((v / brightnessDaemon.maxBrightness) * 100);
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            if (!getProc.running) getProc.running = true;
        }
    }
}
