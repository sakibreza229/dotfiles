pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: batteryDaemon

    property int percentage: 100
    property int health: 100
    property string status: "Unknown"

    readonly property color accent: percentage > 50
        ? "#a6e3a1"
        : (percentage <= 20 ? "#f38ba8" : "#f9e2af")

    Process {
        id: getBatteryProc
        command: [
            "sh", "-c",
            "cap=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null); " +
            "st=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null); " +
            "ef=$(cat /sys/class/power_supply/BAT0/energy_full 2>/dev/null || cat /sys/class/power_supply/BAT0/charge_full 2>/dev/null || echo 0); " +
            "ed=$(cat /sys/class/power_supply/BAT0/energy_full_design 2>/dev/null || cat /sys/class/power_supply/BAT0/charge_full_design 2>/dev/null || echo 0); " +
            "printf '%s|%s|%s|%s\\n' \"$cap\" \"$st\" \"$ef\" \"$ed\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) batteryDaemon.percentage = Math.max(0, Math.min(100, pct));
                if (parts[1]) batteryDaemon.status = parts[1].trim();
                var ef = parseFloat(parts[2]);
                var ed = parseFloat(parts[3]);
                if (!isNaN(ef) && !isNaN(ed) && ed > 0) {
                    batteryDaemon.health = Math.max(0, Math.min(100, Math.round((ef / ed) * 100)));
                }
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
