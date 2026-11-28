import QtQuick
import "../../daemon/hyprland"
import "../../daemon/theme"

Rectangle {
    id: workspaceWidget

    height: 28
    width: wsRow.implicitWidth + 14
    radius: 6
    color: ThemeDaemon.bgPill

    Row {
        id: wsRow
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: [1, 2, 3, 4, 5, 6]

            Item {
                id: wsButton
                required property int modelData
                readonly property bool isActive: HyprlandDaemon.currentWsId === modelData
                readonly property bool hasWindows: HyprlandDaemon.occupiedWorkspaces[modelData] === true

                width: 18
                height: 22

                // Ring indicator (constant size, color-only active/hover states)
                Rectangle {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    radius: 7
                    color: "transparent"
                    border.width: 1.4
                    border.color: wsButton.isActive
                        ? ThemeDaemon.accent
                        : (wsMouse.containsMouse ? ThemeDaemon.textBody : "#80cdd6f4")

                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    // Inner dot for active or occupied workspace
                    Rectangle {
                        anchors.centerIn: parent
                        width: (wsButton.isActive || wsButton.hasWindows) ? 6 : 0
                        height: (wsButton.isActive || wsButton.hasWindows) ? 6 : 0
                        radius: width / 2
                        color: wsButton.isActive ? ThemeDaemon.accent : "#80cdd6f4"
                        opacity: (wsButton.isActive || wsButton.hasWindows) ? 1 : 0

                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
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
            if (dy > 0) {
                var prev = HyprlandDaemon.currentWsId > 1 ? HyprlandDaemon.currentWsId - 1 : 6;
                HyprlandDaemon.switchWorkspace(prev);
            } else if (dy < 0) {
                var next = HyprlandDaemon.currentWsId < 6 ? HyprlandDaemon.currentWsId + 1 : 1;
                HyprlandDaemon.switchWorkspace(next);
            }
        }
    }
}
