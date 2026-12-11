pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: hyprDaemon

    property int currentWsId: 1
    property string activeAddress: ""
    property string activeTitle: ""
    property string activeAppClass: ""
    property bool activeFloating: false
    property bool activePinned: false
    property int activeX: 0
    property int activeY: 0
    property int activeWidth: 0
    property int activeHeight: 0
    property var occupiedWorkspaces: ({})
    property string workspaceStyle: "ring" // "dot" | "ring" | "square" | "name" | "number"
    property var wsConfig: ({
        style: "ring",
        dotSize: 10,
        activeWidth: 26,
        activeHeight: 10,
        spacing: 4,
        horizontalMargin: 5,
        animDuration: 180,
        count: 6,
        wrapOn: true,
        customColors: false,
        activeColor: "#89b4fa",
        inactiveColor: "#6c7086"
    })

    function defaultWsConfig() {
        return {
            style: "ring",
            dotSize: 10,
            activeWidth: 26,
            activeHeight: 10,
            spacing: 4,
            horizontalMargin: 5,
            animDuration: 180,
            count: 6,
            wrapOn: true,
            customColors: false,
            activeColor: "#89b4fa",
            inactiveColor: "#6c7086"
        };
    }

    function saveSettings() {
        var b64 = Qt.btoa(unescape(encodeURIComponent(JSON.stringify({
            workspaceStyle: workspaceStyle,
            wsConfig: wsConfig
        }))));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' '" + b64 + "' | base64 -d > \"$HOME/.cache/quickshell/settings.json\""
        ]);
    }

    function setWorkspaceStyle(style) {
        updateWsConfig({ style: style });
    }

    function updateWsConfig(patch) {
        var next = Object.assign({}, wsConfig, patch);
        wsConfig = next;
        workspaceStyle = next.style || "ring";
        saveSettings();
    }

    function resetWsConfig() {
        var def = defaultWsConfig();
        wsConfig = def;
        workspaceStyle = def.style;
        saveSettings();
    }

    Process {
        id: loadSettingsProc
        command: ["sh", "-c", "cat \"$HOME/.cache/quickshell/settings.json\" 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    if (parsed) {
                        var merged = Object.assign({}, hyprDaemon.defaultWsConfig(), parsed.wsConfig || {});
                        if (parsed.workspaceStyle && (!parsed.wsConfig || !parsed.wsConfig.style)) {
                            merged.style = parsed.workspaceStyle;
                        }
                        if (merged.style === "name") merged.style = "ring";
                        hyprDaemon.wsConfig = merged;
                        hyprDaemon.workspaceStyle = merged.style;
                    }
                } catch (e) {}
            }
        }
    }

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

    function moveWindowExact(address, x, y) {
        if (!address || moveWindowProc.running) return;
        moveWindowProc.command = [
            "hyprctl", "dispatch",
            "hl.dsp.window.move({ x = " + Math.round(x) + ", y = " + Math.round(y) + ", exact = true, window = 'address:" + address + "' })"
        ];
        moveWindowProc.running = true;
    }

    function toggleWindowFloat(address) {
        if (!address) return;
        Quickshell.execDetached([
            "hyprctl", "dispatch",
            "hl.dsp.window.float({ action = 'toggle', window = 'address:" + address + "' })"
        ]);
    }

    Process {
        id: moveWindowProc
        running: false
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
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var obj = JSON.parse(text);
                    hyprDaemon.activeAddress = obj.address || "";
                    if (obj.class) hyprDaemon.activeAppClass = obj.class;
                    if (obj.title) hyprDaemon.activeTitle = obj.title;
                    if (obj.workspace && obj.workspace.id) hyprDaemon.currentWsId = obj.workspace.id;
                    hyprDaemon.activeFloating = (obj.floating === true);
                    hyprDaemon.activePinned = (obj.pinned === true);
                    if (obj.at && obj.at.length >= 2) {
                        hyprDaemon.activeX = obj.at[0];
                        hyprDaemon.activeY = obj.at[1];
                    }
                    if (obj.size && obj.size.length >= 2) {
                        hyprDaemon.activeWidth = obj.size[0];
                        hyprDaemon.activeHeight = obj.size[1];
                    }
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
