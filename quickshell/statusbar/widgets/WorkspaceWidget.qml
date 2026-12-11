import QtQuick
import "../../daemon/hyprland"
import "../../daemon/theme"

Rectangle {
    id: workspaceWidget

    readonly property var cfg: HyprlandDaemon.wsConfig || ({})
    readonly property string wsStyle: cfg.style || HyprlandDaemon.workspaceStyle || "ring"
    readonly property int dotSize: Math.max(8, Math.min(20, cfg.dotSize !== undefined ? cfg.dotSize : 10))
    readonly property int activeW: Math.max(dotSize, Math.min(44, cfg.activeWidth !== undefined ? cfg.activeWidth : 26))
    readonly property int activeH: Math.max(8, Math.min(20, cfg.activeHeight !== undefined ? cfg.activeHeight : 10))
    readonly property int wsSpacing: Math.max(1, Math.min(14, cfg.spacing !== undefined ? cfg.spacing : 4))
    readonly property int hMargin: Math.max(3, Math.min(20, cfg.horizontalMargin !== undefined ? cfg.horizontalMargin : 5))
    readonly property int animMs: Math.max(0, Math.min(500, cfg.animDuration !== undefined ? cfg.animDuration : 180))
    readonly property int wsCount: Math.max(2, Math.min(10, cfg.count !== undefined ? cfg.count : 6))
    readonly property bool wrapOn: cfg.wrapOn !== undefined ? cfg.wrapOn : true
    readonly property bool useCustomColors: cfg.customColors === true
    readonly property color activeCol: useCustomColors ? (cfg.activeColor || ThemeDaemon.accent) : ThemeDaemon.accent
    readonly property color inactiveCol: useCustomColors ? (cfg.inactiveColor || ThemeDaemon.textMuted) : "#80cdd6f4"

    readonly property var wsModel: {
        var arr = [];
        for (var i = 1; i <= wsCount; i++) arr.push(i);
        return arr;
    }

    height: 28
    width: wsRow.implicitWidth + hMargin * 2
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: workspaceWidget.animMs; easing.type: Easing.OutCubic } }

    Row {
        id: wsRow
        anchors.centerIn: parent
        spacing: workspaceWidget.wsSpacing

        Repeater {
            model: workspaceWidget.wsModel

            Item {
                id: wsButton
                required property int modelData
                readonly property bool isActive: HyprlandDaemon.currentWsId === modelData
                readonly property bool hasWindows: HyprlandDaemon.occupiedWorkspaces[modelData] === true
                readonly property string labelStr: String(modelData)

                width: {
                    if (workspaceWidget.wsStyle === "dot" || workspaceWidget.wsStyle === "square") {
                        return wsButton.isActive ? workspaceWidget.activeW : workspaceWidget.dotSize;
                    }
                    if (workspaceWidget.wsStyle === "number") return Math.max(20, wsText.implicitWidth + 8);
                    return Math.max(16, workspaceWidget.dotSize + 6);
                }
                height: 24

                Behavior on width { NumberAnimation { duration: workspaceWidget.animMs; easing.type: Easing.OutCubic } }

                // 0. Dot / 2. Square mode
                Rectangle {
                    visible: workspaceWidget.wsStyle === "dot" || workspaceWidget.wsStyle === "square"
                    anchors.centerIn: parent
                    width: wsButton.isActive ? workspaceWidget.activeW : workspaceWidget.dotSize
                    height: wsButton.isActive ? workspaceWidget.activeH : workspaceWidget.dotSize
                    radius: workspaceWidget.wsStyle === "dot" ? (height / 2) : 2
                    color: wsButton.isActive
                        ? workspaceWidget.activeCol
                        : (wsMouse.containsMouse ? ThemeDaemon.textBody : workspaceWidget.inactiveCol)
                    opacity: wsButton.isActive ? 1.0 : (wsButton.hasWindows ? 0.9 : 0.45)

                    Behavior on width { NumberAnimation { duration: workspaceWidget.animMs; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: workspaceWidget.animMs; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }

                // 1. Ring mode
                Rectangle {
                    visible: workspaceWidget.wsStyle === "ring"
                    anchors.centerIn: parent
                    width: workspaceWidget.dotSize + 6
                    height: workspaceWidget.dotSize + 6
                    radius: width / 2
                    color: "transparent"
                    border.width: 1.4
                    border.color: wsButton.isActive
                        ? workspaceWidget.activeCol
                        : (wsMouse.containsMouse ? ThemeDaemon.textBody : workspaceWidget.inactiveCol)

                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    Rectangle {
                        anchors.centerIn: parent
                        width: (wsButton.isActive || wsButton.hasWindows) ? Math.max(4, Math.round(workspaceWidget.dotSize * 0.7)) : 0
                        height: width
                        radius: width / 2
                        color: wsButton.isActive ? workspaceWidget.activeCol : workspaceWidget.inactiveCol
                        opacity: (wsButton.isActive || wsButton.hasWindows) ? 1 : 0

                        Behavior on width { NumberAnimation { duration: workspaceWidget.animMs; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: workspaceWidget.animMs; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }

                // 3. Number mode
                Rectangle {
                    visible: workspaceWidget.wsStyle === "number"
                    anchors.centerIn: parent
                    width: parent.width
                    height: 20
                    radius: 5
                    color: wsButton.isActive
                        ? workspaceWidget.activeCol
                        : (wsMouse.containsMouse ? ThemeDaemon.bgHover : "transparent")

                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Text {
                    id: wsText
                    visible: workspaceWidget.wsStyle === "number"
                    anchors.centerIn: parent
                    text: wsButton.labelStr
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: Math.max(11, Math.min(15, workspaceWidget.dotSize + 2))
                    font.weight: wsButton.isActive ? Font.Bold : Font.Medium
                    color: wsButton.isActive
                        ? ThemeDaemon.textOnAccent
                        : (wsButton.hasWindows ? ThemeDaemon.textPrimary : workspaceWidget.inactiveCol)
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HyprlandDaemon.switchWorkspace(wsButton.modelData)
                }
            }
        }
    }

    // Scroll wheel over workspaces to switch
    WheelHandler {
        acceptedDevices: PointerDevice.AllPointerTypes
        onWheel: event => {
            var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
            var cur = HyprlandDaemon.currentWsId;
            var maxWs = workspaceWidget.wsCount;
            if (dy > 0) {
                var prev = cur > 1 ? cur - 1 : (workspaceWidget.wrapOn ? maxWs : 1);
                if (prev !== cur) HyprlandDaemon.switchWorkspace(prev);
            } else if (dy < 0) {
                var next = cur < maxWs ? cur + 1 : (workspaceWidget.wrapOn ? 1 : maxWs);
                if (next !== cur) HyprlandDaemon.switchWorkspace(next);
            }
        }
    }
}
