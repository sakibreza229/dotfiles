pragma Singleton
import QtQuick
import Quickshell

Scope {
    id: screenshotTool

    property string saveDir: "/home/sr/Pictures/Screenshots"

    function captureRegion() {
        delayTimer.mode = "region";
        delayTimer.restart();
    }

    function captureFull() {
        delayTimer.mode = "full";
        delayTimer.restart();
    }

    // Small delay lets QuickToolsPanel fade out before slurp/grim captures the screen
    Timer {
        id: delayTimer
        property string mode: "region"
        interval: 180
        repeat: false
        onTriggered: {
            var dir = screenshotTool.saveDir;
            if (mode === "full") {
                Quickshell.execDetached([
                    "sh", "-c",
                    "mkdir -p '" + dir + "' && f='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && grim \"$f\" && wl-copy < \"$f\""
                ]);
            } else {
                Quickshell.execDetached([
                    "sh", "-c",
                    "mkdir -p '" + dir + "' && area=$(slurp) || exit 0; [ -n \"$area\" ] && f='" + dir + "/screenshot-'$(date +%Y%m%d-%H%M%S)'.png' && grim -g \"$area\" \"$f\" && wl-copy < \"$f\""
                ]);
            }
        }
    }
}
