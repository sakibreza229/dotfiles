import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../daemon/theme"

Rectangle {
    id: systemTrayWidget

    property var screenRef: null
    property real panelAnchorX: 12

    readonly property int appCount: (typeof SystemTray !== "undefined" && SystemTray.items) ? SystemTray.items.values.length : 0
    visible: appCount > 0
    height: 28
    width: trayRow.implicitWidth + 10
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    property bool panelOpen: false
    property string expandedKey: ""

    function itemKey(item) {
        if (!item) return "";
        return (item.id || "") + "|" + (item.title || "");
    }

    function openPanel() {
        expandedKey = "";
        panelOpen = true;
    }

    function closePanel() {
        expandedKey = "";
        panelOpen = false;
    }

    function togglePanel() {
        if (panelOpen) closePanel();
        else openPanel();
    }

    PanelWindow {
        id: trayPanelWindow

        screen: systemTrayWidget.screenRef
        visible: systemTrayWidget.panelOpen || trayCard.opacity > 0.01
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: systemTrayWidget.panelOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: systemTrayWidget.panelOpen
            onClicked: systemTrayWidget.closePanel()
        }

        Rectangle {
            id: trayCard
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: 6
            anchors.leftMargin: Math.max(8, Math.min(trayPanelWindow.width - width - 8, systemTrayWidget.panelAnchorX))
            width: 280
            height: Math.min(480, trayCol.implicitHeight + 24)
            radius: 16
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.border
            border.width: 1

            focus: systemTrayWidget.panelOpen
            Keys.onEscapePressed: systemTrayWidget.closePanel()

            opacity: systemTrayWidget.panelOpen ? 1.0 : 0.0
            scale: systemTrayWidget.panelOpen ? 1.0 : 0.96
            transformOrigin: Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                z: -1
            }

            ColumnLayout {
                id: trayCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 12
                }
                spacing: 10

                // Header ("Tray"   "2 apps  ⚙")
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Tray"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }

                    Text {
                        text: systemTrayWidget.appCount + (systemTrayWidget.appCount === 1 ? " app" : " apps")
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                    }

                    Text {
                        text: "󰒓"
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                    }
                }

                // Tray App Cards
                Repeater {
                    model: SystemTray.items

                    delegate: Rectangle {
                        id: appCard
                        required property var modelData
                        readonly property string myKey: systemTrayWidget.itemKey(modelData)
                        readonly property bool isExpanded: systemTrayWidget.expandedKey === myKey && modelData.hasMenu && modelData.menu
                        property var menuStack: []

                        Layout.fillWidth: true
                        Layout.preferredHeight: cardInnerCol.implicitHeight + 12
                        radius: 14
                        color: ThemeDaemon.bgPill
                        border.color: isExpanded ? ThemeDaemon.border : ThemeDaemon.borderSoft
                        border.width: 1

                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                        QsMenuOpener {
                            id: cardMenuOpener
                            menu: appCard.modelData.menu || null
                        }

                        ColumnLayout {
                            id: cardInnerCol
                            anchors {
                                top: parent.top
                                left: parent.left
                                right: parent.right
                                margins: 6
                            }
                            spacing: 6

                            // App Header Row
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                radius: 10
                                color: appHeaderMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                                Behavior on color { ColorAnimation { duration: 100 } }

                                RowLayout {
                                    z: 1
                                    anchors {
                                        fill: parent
                                        leftMargin: 6
                                        rightMargin: 8
                                    }
                                    spacing: 10

                                    // Rounded icon tile
                                    Rectangle {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        radius: 9
                                        color: ThemeDaemon.bgHoverSoft

                                        IconImage {
                                            anchors.centerIn: parent
                                            width: 18
                                            height: 18
                                            source: appCard.modelData.icon
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: appCard.modelData.title || appCard.modelData.id || "App"
                                        color: ThemeDaemon.textPrimary
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    // Expand / Menu button (⋮ or ⌃)
                                    Rectangle {
                                        visible: appCard.modelData.hasMenu
                                        Layout.preferredWidth: 24
                                        Layout.preferredHeight: 24
                                        radius: 6
                                        z: 2
                                        color: expandMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: appCard.isExpanded ? "⌃" : "⋮"
                                            color: ThemeDaemon.textSecondary
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: appCard.isExpanded ? 13 : 14
                                            font.weight: Font.Bold
                                        }

                                        MouseArea {
                                            id: expandMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: mouse => {
                                                mouse.accepted = true;
                                                appCard.menuStack = [];
                                                cardMenuOpener.menu = appCard.modelData.menu;
                                                systemTrayWidget.expandedKey = appCard.isExpanded ? "" : appCard.myKey;
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: appHeaderMouse
                                    z: -1
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton || appCard.modelData.onlyMenu) {
                                            if (appCard.modelData.hasMenu) {
                                                appCard.menuStack = [];
                                                cardMenuOpener.menu = appCard.modelData.menu;
                                                systemTrayWidget.expandedKey = appCard.isExpanded ? "" : appCard.myKey;
                                            }
                                        } else {
                                            appCard.modelData.activate();
                                            systemTrayWidget.closePanel();
                                        }
                                    }
                                }
                            }

                            // Divider when expanded
                            Rectangle {
                                visible: appCard.isExpanded
                                Layout.fillWidth: true
                                Layout.leftMargin: 8
                                Layout.rightMargin: 8
                                Layout.preferredHeight: 1
                                color: ThemeDaemon.borderSoft
                            }

                            // Inline Menu Items
                            ColumnLayout {
                                visible: appCard.isExpanded
                                Layout.fillWidth: true
                                spacing: 2

                                // Submenu Back button
                                Rectangle {
                                    visible: appCard.menuStack.length > 0
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 28
                                    radius: 7
                                    color: subBackMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        text: "← Back"
                                        color: ThemeDaemon.accent
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 11
                                    }

                                    MouseArea {
                                        id: subBackMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var next = appCard.menuStack.slice();
                                            var prev = next.pop();
                                            appCard.menuStack = next;
                                            cardMenuOpener.menu = prev;
                                        }
                                    }
                                }

                                Repeater {
                                    model: appCard.isExpanded ? cardMenuOpener.children : []

                                    delegate: Item {
                                        id: mItem
                                        required property var modelData
                                        readonly property bool isSep: modelData.isSeparator

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: isSep ? 7 : 30

                                        Rectangle {
                                            visible: mItem.isSep
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            height: 1
                                            color: ThemeDaemon.borderSoft
                                        }

                                        Rectangle {
                                            visible: !mItem.isSep
                                            anchors.fill: parent
                                            radius: 7
                                            color: (mItem.modelData.enabled && mMouse.containsMouse)
                                                ? ThemeDaemon.bgHover
                                                : "transparent"

                                            Behavior on color { ColorAnimation { duration: 90 } }

                                            RowLayout {
                                                anchors {
                                                    fill: parent
                                                    leftMargin: 10
                                                    rightMargin: 10
                                                }
                                                spacing: 8

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: (mItem.modelData.text || "").replace(/&/g, "")
                                                    color: !mItem.modelData.enabled
                                                        ? ThemeDaemon.textMuted
                                                        : (mMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textBody)
                                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                                    font.pixelSize: 11
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    visible: mItem.modelData.hasChildren
                                                    text: "›"
                                                    color: ThemeDaemon.textSecondary
                                                    font.pixelSize: 13
                                                }
                                            }

                                            MouseArea {
                                                id: mMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: mItem.modelData.enabled
                                                cursorShape: mItem.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: {
                                                    if (mItem.modelData.hasChildren) {
                                                        var next = appCard.menuStack.slice();
                                                        next.push(cardMenuOpener.menu);
                                                        appCard.menuStack = next;
                                                        cardMenuOpener.menu = mItem.modelData;
                                                    } else {
                                                        mItem.modelData.triggered();
                                                        systemTrayWidget.closePanel();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Statusbar compact tray icons + drawer chevron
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
                    source: trayItemButton.modelData.icon
                }

                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton || trayItemButton.modelData.onlyMenu) {
                            systemTrayWidget.openPanel();
                        } else {
                            trayItemButton.modelData.activate();
                        }
                    }
                }
            }
        }
    }
}
