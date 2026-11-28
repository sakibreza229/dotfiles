import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

Rectangle {
    id: systemTrayWidget

    visible: (typeof SystemTray !== "undefined" && SystemTray.items) ? (SystemTray.items.values.length > 0) : false
    height: 28
    width: trayRow.implicitWidth + 10
    radius: 6
    color: "#4d1e1e2e"

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Row {
        id: trayRow
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: trayItemButton
                required property var modelData

                width: 20
                height: 20
                radius: 4
                color: itemMouse.containsMouse ? "#313244" : "transparent"

                Behavior on color { ColorAnimation { duration: 120 } }

                IconImage {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    source: {
                        var icon = trayItemButton.modelData.icon || "";
                        if (icon.startsWith("/") || icon.startsWith("file://") || icon.startsWith("image://")) {
                            return icon;
                        }
                        return icon.length > 0 ? Quickshell.iconPath(icon) : "";
                    }
                }

                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            trayItemButton.modelData.activate();
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayItemButton.modelData.hasMenu) {
                                trayItemButton.modelData.secondaryActivate();
                            } else {
                                trayItemButton.modelData.activate();
                            }
                        }
                    }
                }
            }
        }
    }
}
