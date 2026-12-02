import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../daemon/hyprland"
import "../../daemon/theme"

Rectangle {
    id: activeAppWidget

    readonly property string activeAppClass: HyprlandDaemon.activeAppClass
    readonly property string resolvedIcon: getAppIcon(activeAppClass)

    function resolveIconPath(iconName) {
        if (!iconName || iconName.length === 0) return "";
        if (iconName.startsWith("/") || iconName.startsWith("file://") || iconName.startsWith("image://")) {
            return iconName;
        }
        var p = Quickshell.iconPath(iconName, true);
        return p || "";
    }

    function getAppIcon(appClass) {
        if (!appClass || appClass.length === 0) return "";
        var lower = appClass.toLowerCase();

        // 1. Check DesktopEntries for exact desktop file / startupClass match
        if (typeof DesktopEntries !== "undefined") {
            var byId = DesktopEntries.byId(appClass) || DesktopEntries.byId(lower);
            if (byId && byId.icon) {
                var idIcon = resolveIconPath(byId.icon);
                if (idIcon.length > 0) return idIcon;
            }
            if (DesktopEntries.applications) {
                var apps = DesktopEntries.applications.values;
                for (var i = 0; i < apps.length; i++) {
                    var app = apps[i];
                    if (!app || !app.icon) continue;
                    var appId = (app.id || "").toLowerCase();
                    var wmClass = (app.startupClass || "").toLowerCase();
                    if (appId === lower || wmClass === lower) {
                        var found = resolveIconPath(app.icon);
                        if (found.length > 0) return found;
                    }
                }
            }
        }

        var iconMap = {
            "code-oss": "com.visualstudio.code.oss",
            "code": "com.visualstudio.code.oss",
            "vscode": "com.visualstudio.code",
            "spotify": "spotify-client",
            "antigravity-ide": "antigravity-ide"
        };

        if (iconMap[lower]) {
            var mapped = Quickshell.iconPath(iconMap[lower], true);
            if (mapped) return mapped;
        }

        var path = Quickshell.iconPath(lower, true);
        if (path) return path;

        if (lower !== appClass) {
            path = Quickshell.iconPath(appClass, true);
            if (path) return path;
        }

        return "";
    }

    function getAppName(appClass) {
        if (!appClass || appClass.length === 0) return "";
        var lower = appClass.toLowerCase();

        var nameMap = {
            "code-oss": "Code",
            "code": "VS Code",
            "vscode": "VS Code",
            "antigravity-ide": "Antigravity",
            "kitty": "Kitty",
            "firefox": "Firefox",
            "google-chrome": "Chrome",
            "chromium": "Chromium",
            "spotify": "Spotify",
            "discord": "Discord",
            "vesktop": "Discord",
            "telegram-desktop": "Telegram",
            "steam": "Steam",
            "thunar": "Thunar",
            "org.kde.dolphin": "Dolphin",
            "dolphin": "Dolphin",
            "nautilus": "Files"
        };

        if (nameMap[lower]) return nameMap[lower];

        if (appClass.indexOf(".") !== -1) {
            var parts = appClass.split(".");
            var last = parts[parts.length - 1];
            if (last.length > 0) return last.charAt(0).toUpperCase() + last.slice(1);
        }

        return appClass.charAt(0).toUpperCase() + appClass.slice(1);
    }

    height: 28
    width: appRow.implicitWidth + 14
    radius: 6
    color: (appMenuOpen || appMouse.containsMouse) ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

    Behavior on color { ColorAnimation { duration: 120 } }

    property bool appMenuOpen: false
    property real menuAnchorX: 80

    function openAppMenu() {
        if (activeAppClass.length === 0) return;
        HyprlandDaemon.refreshActiveWindow();
        var pos = activeAppWidget.mapToItem(null, 0, 0);
        menuAnchorX = pos.x + 8;
        appMenuOpen = true;
    }

    function closeAppMenu() {
        appMenuOpen = false;
    }

    PanelWindow {
        id: appMenuWindow

        visible: activeAppWidget.appMenuOpen || menuCard.opacity > 0.01
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: activeAppWidget.appMenuOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: activeAppWidget.appMenuOpen
            onClicked: activeAppWidget.closeAppMenu()
        }

        Rectangle {
            id: menuCard
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.topMargin: 6
            anchors.leftMargin: Math.max(8, Math.min(appMenuWindow.width - width - 8, activeAppWidget.menuAnchorX))
            width: 215
            height: menuCol.implicitHeight + 16
            radius: 10
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.border
            border.width: 1

            focus: activeAppWidget.appMenuOpen
            Keys.onEscapePressed: activeAppWidget.closeAppMenu()

            opacity: activeAppWidget.appMenuOpen ? 1.0 : 0.0
            scale: activeAppWidget.appMenuOpen ? 1.0 : 0.96
            transformOrigin: Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: menuCol
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 8
                }
                spacing: 5

                // Pin Window
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 6
                    color: HyprlandDaemon.activePinned
                        ? ThemeDaemon.bgHover
                        : (pinMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰐃"
                            color: HyprlandDaemon.activePinned ? ThemeDaemon.accentYellow : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                        }

                        Text {
                            Layout.fillWidth: true
                            text: HyprlandDaemon.activePinned ? "Unpin Window" : "Pin Window"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: pinMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            HyprlandDaemon.toggleActivePin();
                            activeAppWidget.closeAppMenu();
                        }
                    }
                }

                // Float / Tile Toggle
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 6
                    color: HyprlandDaemon.activeFloating
                        ? ThemeDaemon.bgHover
                        : (floatMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰖯"
                            color: HyprlandDaemon.activeFloating ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                        }

                        Text {
                            Layout.fillWidth: true
                            text: HyprlandDaemon.activeFloating ? "Tile Window" : "Float Window"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: floatMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            HyprlandDaemon.toggleActiveFloat();
                            activeAppWidget.closeAppMenu();
                        }
                    }
                }

                // Drag / Move Window (interactive mouse drag)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 6
                    color: dragMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰆾"
                            color: dragMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Move Window"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: dragMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            activeAppWidget.closeAppMenu();
                            activeAppWidget.startInteractiveDrag();
                        }
                    }
                }

                // Move to Workspace
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54
                    radius: 6
                    color: ThemeDaemon.bgPill

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 7
                        spacing: 5

                        Text {
                            text: "Move to Workspace"
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Repeater {
                                model: [1, 2, 3, 4, 5, 6]

                                delegate: Rectangle {
                                    id: wsTile
                                    required property int modelData
                                    readonly property bool isCur: HyprlandDaemon.currentWsId === modelData

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    radius: 5
                                    color: isCur
                                        ? ThemeDaemon.accent
                                        : (wsTileMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgTrack)
                                    Behavior on color { ColorAnimation { duration: 100 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: wsTile.modelData
                                        color: wsTile.isCur ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 10
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: wsTileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            HyprlandDaemon.moveActiveToWorkspace(wsTile.modelData);
                                            activeAppWidget.closeAppMenu();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Exit / Close App
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 6
                    color: exitMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        VectorIcon {
                            name: "power"
                            color: ThemeDaemon.accentRed
                            size: 13
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Exit App"
                            color: ThemeDaemon.accentRed
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: exitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            HyprlandDaemon.closeActiveWindow();
                            activeAppWidget.closeAppMenu();
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        id: appMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.RightButton
        cursorShape: activeAppWidget.activeAppClass.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (activeAppWidget.appMenuOpen) activeAppWidget.closeAppMenu();
                else activeAppWidget.openAppMenu();
            }
        }
    }

    property bool dragActive: false
    property string dragAddress: ""
    property int dragOrigX: 0
    property int dragOrigY: 0
    property int dragWidth: 600
    property int dragHeight: 400
    property bool dragWasFloating: false

    function startInteractiveDrag() {
        var addr = HyprlandDaemon.activeAddress;
        if (!addr || addr.length === 0) return;
        dragAddress = addr;
        dragOrigX = HyprlandDaemon.activeX;
        dragOrigY = HyprlandDaemon.activeY;
        dragWidth = HyprlandDaemon.activeWidth > 0 ? HyprlandDaemon.activeWidth : 600;
        dragHeight = HyprlandDaemon.activeHeight > 0 ? HyprlandDaemon.activeHeight : 400;
        dragWasFloating = HyprlandDaemon.activeFloating;
        if (!dragWasFloating) {
            HyprlandDaemon.toggleWindowFloat(addr);
            HyprlandDaemon.activeFloating = true;
        }
        dragActive = true;
    }

    function finishInteractiveDrag() {
        dragActive = false;
        HyprlandDaemon.refreshActiveWindow();
    }

    function cancelInteractiveDrag() {
        if (dragAddress.length > 0) {
            HyprlandDaemon.moveWindowExact(dragAddress, dragOrigX, dragOrigY);
            if (!dragWasFloating) {
                HyprlandDaemon.toggleWindowFloat(dragAddress);
                HyprlandDaemon.activeFloating = false;
            }
        }
        dragActive = false;
        HyprlandDaemon.refreshActiveWindow();
    }

    PanelWindow {
        id: dragOverlay
        visible: activeAppWidget.dragActive
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.namespace: "quickshell-window-drag"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: activeAppWidget.dragActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        FocusScope {
            anchors.fill: parent
            focus: activeAppWidget.dragActive

            Keys.onEscapePressed: activeAppWidget.cancelInteractiveDrag()

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.ClosedHandCursor

                onPositionChanged: mouse => {
                    if (!activeAppWidget.dragActive) return;
                    var targetX = Math.round(mouse.x - activeAppWidget.dragWidth / 2);
                    var targetY = Math.round(Math.max(46, mouse.y - 18));
                    HyprlandDaemon.moveWindowExact(activeAppWidget.dragAddress, targetX, targetY);
                }

                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        activeAppWidget.cancelInteractiveDrag();
                    } else if (mouse.button === Qt.LeftButton) {
                        activeAppWidget.finishInteractiveDrag();
                    }
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 28
                implicitWidth: dragHintText.implicitWidth + 24
                implicitHeight: 30
                radius: 15
                color: ThemeDaemon.bgSurface
                border.color: ThemeDaemon.borderSoft
                border.width: 1

                Text {
                    id: dragHintText
                    anchors.centerIn: parent
                    text: "Move mouse to drag  •  Click to drop  •  Right-click / Esc to cancel"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }

    RowLayout {
        id: appRow
        anchors.centerIn: parent
        spacing: 6

        Item {
            id: appIconBox
            Layout.preferredWidth: 16
            Layout.preferredHeight: 16
            visible: activeAppWidget.resolvedIcon.length > 0

            IconImage {
                anchors.fill: parent
                width: 16
                height: 16
                source: activeAppWidget.resolvedIcon
            }
        }

        Text {
            text: "󱂬"
            color: ThemeDaemon.accentSecondary
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 12
            visible: !appIconBox.visible
        }

        Text {
            text: activeAppWidget.activeAppClass.length > 0 ? activeAppWidget.getAppName(activeAppWidget.activeAppClass) : "Desktop"
            color: activeAppWidget.activeAppClass.length > 0 ? ThemeDaemon.textPrimary : "#e2e8f0"
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }
}
