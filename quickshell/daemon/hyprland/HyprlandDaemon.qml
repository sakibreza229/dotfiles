pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: hyprDaemon

    property int currentWsId: 1
    property string activeTitle: ""
    property string activeAppClass: ""

    function switchWorkspace(id) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"]);
        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(id)]);
    }

    Process {
        id: initWindowProc
        command: ["hyprctl", "activewindow", "-j"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    var obj = JSON.parse(data);
                    if (obj.class) hyprDaemon.activeAppClass = obj.class;
                    if (obj.title) hyprDaemon.activeTitle = obj.title;
                    if (obj.workspace && obj.workspace.id) hyprDaemon.currentWsId = obj.workspace.id;
                } catch(e) {}
            }
        }
    }

    Socket {
        id: hyprSocket
        path: Hyprland.eventSocketPath
        connected: Hyprland.eventSocketPath.length > 0
        parser: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                var str = line.trim();
                if (str.startsWith("workspace>>")) {
                    var ws = parseInt(str.substring(11));
                    if (!isNaN(ws) && ws > 0) hyprDaemon.currentWsId = ws;
                } else if (str.startsWith("activewindow>>")) {
                    var rest = str.substring(14);
                    var comma = rest.indexOf(",");
                    var cls = (comma !== -1) ? rest.substring(0, comma).trim() : rest.trim();
                    var title = (comma !== -1) ? rest.substring(comma + 1).trim() : "";
                    hyprDaemon.activeAppClass = cls;
                    hyprDaemon.activeTitle = title;
                }
            }
        }
    }
}
