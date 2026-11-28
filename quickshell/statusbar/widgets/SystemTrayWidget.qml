import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../daemon/theme"

Rectangle {
    id: systemTrayWidget

    visible: (typeof SystemTray !== "undefined" && SystemTray.items) ? (SystemTray.items.values.length > 0) : false
    height: 28
    width: trayRow.implicitWidth + 10
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    property var activeTrayItem: null
    property var menuStack: []
    property real menuAnchorX: 12
    property bool menuOpen: false

    function openMenuFor(trayItem, itemWidget) {
        if (!trayItem || !trayItem.hasMenu || !trayItem.menu) return;
        var pos = itemWidget.mapToItem(null, 0, 0);
        menuAnchorX = pos.x + 8;
        activeTrayItem = trayItem;
        menuStack = [];
        menuOpener.menu = trayItem.menu;
        menuOpen = true;
    }

    function closeMenu() {
        menuOpen = false;
    }

    QsMenuOpener {
        id: menuOpener
        menu: null
    }

    PanelWindow {
        id: trayMenuWindow

        visible: systemTrayWidget.menuOpen || menuCard.opacity > 0.01
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: systemTrayWidget.menuOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: systemTrayWidget.menuOpen
            onClicked: systemTrayWidget.closeMenu()
        }

        Rectangle {
            id: menuCard
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: 6
            anchors.leftMargin: Math.max(8, Math.min(trayMenuWindow.width - width - 8, systemTrayWidget.menuAnchorX))
            width: 210
            height: menuCol.implicitHeight + 14
            radius: 10
            color: ThemeDaemon.bgElevated
            border.color: ThemeDaemon.border
            border.width: 1

            focus: systemTrayWidget.menuOpen
            Keys.onEscapePressed: systemTrayWidget.closeMenu()

            opacity: systemTrayWidget.menuOpen ? 1.0 : 0.0
            scale: systemTrayWidget.menuOpen ? 1.0 : 0.96
            transformOrigin: Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: menuCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 7
                }
                spacing: 3

                // Back button when inside a submenu
                Rectangle {
                    visible: systemTrayWidget.menuStack.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    radius: 6
                    color: backMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        text: "← Back"
                        color: ThemeDaemon.accent
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var next = systemTrayWidget.menuStack.slice();
                            var prev = next.pop();
                            systemTrayWidget.menuStack = next;
                            menuOpener.menu = prev;
                        }
                    }
                }

                Repeater {
                    model: menuOpener.children

                    delegate: Item {
                        id: entryWrap
                        required property var modelData

                        readonly property bool isSep: modelData.isSeparator
                        Layout.fillWidth: true
                        Layout.preferredHeight: isSep ? 7 : 30

                        // Separator
                        Rectangle {
                            visible: entryWrap.isSep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            height: 1
                            color: ThemeDaemon.border
                        }

                        // Menu item button
                        Rectangle {
                            visible: !entryWrap.isSep
                            anchors.fill: parent
                            radius: 6
                            color: (entryWrap.modelData.enabled && entryMouse.containsMouse)
                                ? ThemeDaemon.bgHover
                                : "transparent"

                            Behavior on color { ColorAnimation { duration: 90 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                IconImage {
                                    visible: (entryWrap.modelData.icon || "").length > 0
                                    Layout.preferredWidth: 14
                                    Layout.preferredHeight: 14
                                    source: {
                                        var ic = entryWrap.modelData.icon || "";
                                        if (ic.startsWith("/") || ic.startsWith("file://") || ic.startsWith("image://")) return ic;
                                        return ic.length > 0 ? Quickshell.iconPath(ic) : "";
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (entryWrap.modelData.text || "").replace(/&/g, "")
                                    color: !entryWrap.modelData.enabled
                                        ? ThemeDaemon.textMuted
                                        : (entryMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textBody)
                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: entryWrap.modelData.hasChildren
                                    text: "›"
                                    color: ThemeDaemon.textSecondary
                                    font.pixelSize: 13
                                }
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: entryWrap.modelData.enabled
                                cursorShape: entryWrap.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (entryWrap.modelData.hasChildren) {
                                        var next = systemTrayWidget.menuStack.slice();
                                        next.push(menuOpener.menu);
                                        systemTrayWidget.menuStack = next;
                                        menuOpener.menu = entryWrap.modelData;
                                    } else {
                                        entryWrap.modelData.triggered();
                                        systemTrayWidget.closeMenu();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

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
                color: itemMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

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
                            if (trayItemButton.modelData.onlyMenu && trayItemButton.modelData.hasMenu) {
                                systemTrayWidget.openMenuFor(trayItemButton.modelData, trayItemButton);
                            } else {
                                trayItemButton.modelData.activate();
                            }
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayItemButton.modelData.hasMenu) {
                                systemTrayWidget.openMenuFor(trayItemButton.modelData, trayItemButton);
                            } else {
                                trayItemButton.modelData.secondaryActivate();
                            }
                        }
                    }
                }
            }
        }
    }
}
