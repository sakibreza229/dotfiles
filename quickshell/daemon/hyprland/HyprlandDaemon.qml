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
    property bool activeFloating: false
    property bool activePinned: false
    property var occupiedWorkspaces: ({})

    function switchWorkspace(id) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"]);
        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(id)]);
    }

    function refreshActiveWindow() {
        if (!initWindowProc.running) {
            initWindowProc.running = true;
        }
    }

    function toggleActiveFloat() {
        activeFloating = !activeFloating;
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.float({ action = 'toggle' })"]);
    }

    function toggleActivePin() {
        activePinned = !activePinned;
        Quickshell.execDetached(["sh", "-c", "hyprctl dispatch \"hl.dsp.window.pin()\" >/dev/null 2>&1 || hyprctl dispatch pin active >/dev/null 2>&1 || true"]);
    }

    function moveActiveToWorkspace(id) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.move({ workspace = " + id + " })"]);
    }

    function closeActiveWindow() {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.close()"]);
    }

    function refreshWorkspaces() {
        if (!workspacesProc.running) {
            workspacesProc.running = true;
        }
    }

    Process {
        id: workspacesProc
        command: ["hyprctl", "workspaces", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(text);
                    var map = {};
                    for (var i = 0; i < list.length; i++) {
                        if (list[i].id > 0 && list[i].windows > 0) {
                            map[list[i].id] = true;
                        }
                    }
                    hyprDaemon.occupiedWorkspaces = map;
                } catch(e) {}
            }
        }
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
                    hyprDaemon.activeFloating = (obj.floating === true);
                    hyprDaemon.activePinned = (obj.pinned === true);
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
                    hyprDaemon.refreshWorkspaces();
                } else if (str.startsWith("openwindow>>") || str.startsWith("closewindow>>")
                        || str.startsWith("movewindow>>") || str.startsWith("createworkspace>>")
                        || str.startsWith("destroyworkspace>>")) {
                    hyprDaemon.refreshWorkspaces();
                } else if (str.startsWith("activewindow>>")) {
                    var rest = str.substring(14);
                    var comma = rest.indexOf(",");
                    var cls = (comma !== -1) ? rest.substring(0, comma).trim() : rest.trim();
                    var title = (comma !== -1) ? rest.substring(comma + 1).trim() : "";
                    hyprDaemon.activeAppClass = cls;
                    hyprDaemon.activeTitle = title;
                    hyprDaemon.refreshActiveWindow();
                }
            }
        }
    }
}
