pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: batteryDaemon

    property int percentage: 100
    property string status: "Unknown"

    readonly property color accent: percentage > 50
        ? "#a6e3a1"
        : (percentage <= 20 ? "#f38ba8" : "#f9e2af")

    Process {
        id: getBatteryProc
        command: ["sh", "-c", "printf '%s|%s\\n' \"$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)\" \"$(cat /sys/class/power_supply/BAT0/status 2>/dev/null)\""]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) batteryDaemon.percentage = Math.max(0, Math.min(100, pct));
                if (parts[1]) batteryDaemon.status = parts[1].trim();
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getBatteryProc.running) getBatteryProc.running = true;
        }
    }
}
