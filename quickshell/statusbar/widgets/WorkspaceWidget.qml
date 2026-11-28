import QtQuick
import Quickshell

Rectangle {
    id: workspaceWidget

    required property int currentWsId

    function switchWorkspace(id) {
        // Lua-based Hyprland dispatch (user's hyprland.lua configuration)
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + id + " })"]);
        // Standard Hyprland fallback
        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(id)]);
    }

    height: 28
    width: wsRow.implicitWidth + 14
    radius: 6
    color: "#4d1e1e2e"

    Row {
        id: wsRow
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: [1, 2, 3, 4, 5, 6]

            Item {
                id: wsButton
                required property int modelData
                readonly property bool isActive: workspaceWidget.currentWsId === modelData

                width: 18
                height: 22

                // Ring indicator
                Rectangle {
                    anchors.centerIn: parent
                    width: wsButton.isActive ? 16 : 14
                    height: wsButton.isActive ? 16 : 14
                    radius: width / 2
                    color: "transparent"
                    border.width: wsButton.isActive ? 1.5 : 1.2
                    border.color: wsButton.isActive
                        ? "#89b4fa"
                        : (wsMouse.containsMouse ? "#a6adc8" : "#585b70")

                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    // Inner dot for active workspace
                    Rectangle {
                        anchors.centerIn: parent
                        width: wsButton.isActive ? 6 : 0
                        height: wsButton.isActive ? 6 : 0
                        radius: width / 2
                        color: "#89b4fa"
                        opacity: wsButton.isActive ? 1 : 0

                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: workspaceWidget.switchWorkspace(wsButton.modelData)
                }
            }
        }
    }

    // Scroll wheel over workspaces to switch
    WheelHandler {
        onWheel: event => {
            if (event.angleDelta.y > 0) {
                var prev = workspaceWidget.currentWsId > 1 ? workspaceWidget.currentWsId - 1 : 6;
                workspaceWidget.switchWorkspace(prev);
            } else if (event.angleDelta.y < 0) {
                var next = workspaceWidget.currentWsId < 6 ? workspaceWidget.currentWsId + 1 : 1;
                workspaceWidget.switchWorkspace(next);
            }
        }
    }
}
