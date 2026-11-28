import QtQuick
import "../../daemon/hyprland"

Rectangle {
    id: workspaceWidget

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
                readonly property bool isActive: HyprlandDaemon.currentWsId === modelData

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
