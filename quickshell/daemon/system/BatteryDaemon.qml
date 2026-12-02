pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: batteryDaemon

    property int percentage: 100
    property int health: 100
    property string status: "Unknown"
    property string timeStr: ""

    function formatTime(hours) {
        if (!isFinite(hours) || hours <= 0) return "";
        var totalMins = Math.round(hours * 60);
        if (totalMins <= 0) return "";
        var h = Math.floor(totalMins / 60);
        var m = totalMins % 60;
        if (h > 0 && m > 0) return h + "h " + m + "m";
        if (h > 0) return h + "h";
        return m + "m";
    }

    readonly property color accent: percentage > 50
        ? "#a6e3a1"
        : (percentage <= 20 ? "#f38ba8" : "#f9e2af")

    Process {
        id: getBatteryProc
        command: [
            "sh", "-c",
            "cap=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null); " +
            "st=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null); " +
            "if [ -r /sys/class/power_supply/BAT0/energy_full ]; then " +
            "  en=$(cat /sys/class/power_supply/BAT0/energy_now 2>/dev/null || echo 0); " +
            "  ef=$(cat /sys/class/power_supply/BAT0/energy_full 2>/dev/null || echo 0); " +
            "  ed=$(cat /sys/class/power_supply/BAT0/energy_full_design 2>/dev/null || echo 0); " +
            "  pr=$(cat /sys/class/power_supply/BAT0/power_now 2>/dev/null || echo 0); " +
            "else " +
            "  en=$(cat /sys/class/power_supply/BAT0/charge_now 2>/dev/null || echo 0); " +
            "  ef=$(cat /sys/class/power_supply/BAT0/charge_full 2>/dev/null || echo 0); " +
            "  ed=$(cat /sys/class/power_supply/BAT0/charge_full_design 2>/dev/null || echo 0); " +
            "  pr=$(cat /sys/class/power_supply/BAT0/current_now 2>/dev/null || echo 0); " +
            "fi; " +
            "printf '%s|%s|%s|%s|%s|%s\\n' \"$cap\" \"$st\" \"$ef\" \"$ed\" \"$en\" \"$pr\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) batteryDaemon.percentage = Math.max(0, Math.min(100, pct));
                var st = parts[1] ? parts[1].trim() : "Unknown";
                batteryDaemon.status = st;
                var ef = parseFloat(parts[2]);
                var ed = parseFloat(parts[3]);
                var en = parseFloat(parts[4]);
                var pr = Math.abs(parseFloat(parts[5]));
                if (!isNaN(ef) && !isNaN(ed) && ed > 0) {
                    batteryDaemon.health = Math.max(0, Math.min(100, Math.round((ef / ed) * 100)));
                }
                if (st === "Charging" && !isNaN(pr) && pr > 0 && !isNaN(ef) && !isNaN(en) && ef > en) {
                    var tFull = batteryDaemon.formatTime((ef - en) / pr);
                    batteryDaemon.timeStr = tFull.length > 0 ? (tFull + " to full") : "";
                } else if (st === "Discharging" && !isNaN(pr) && pr > 0 && !isNaN(en) && en > 0) {
                    var tEmpty = batteryDaemon.formatTime(en / pr);
                    batteryDaemon.timeStr = tEmpty.length > 0 ? (tEmpty + " remaining") : "";
                } else {
                    batteryDaemon.timeStr = "";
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
