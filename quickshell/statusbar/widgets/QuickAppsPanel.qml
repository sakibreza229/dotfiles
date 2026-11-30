import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../daemon/theme"

PanelWindow {
    id: quickAppsPanel

    property bool isOpen: false
    property var screenRef: null
    property var pinnedIds: []

    signal allAppsRequested()
    signal pinToggled(string appId)

    screen: screenRef
    visible: isOpen || dockWrap.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0

    function open()   { isOpen = true; }
    function close()  { isOpen = false; }
    function toggle() { isOpen ? close() : open(); }

    function normId(s) {
        if (!s) return "";
        return s.toLowerCase().replace(/\.desktop$/, "");
    }

    function findDesktopEntry(idOrClass) {
        if (typeof DesktopEntries === "undefined" || !DesktopEntries.applications) return null;
        var target = normId(idOrClass);
        if (!target) return null;
        var all = DesktopEntries.applications.values;
        // Exact id match
        for (var i = 0; i < all.length; i++) {
            if (normId(all[i].id) === target) return all[i];
        }
        // startupClass / suffix match (e.g. "dolphin" <-> "org.kde.dolphin", "code" <-> "code-oss")
        for (var j = 0; j < all.length; j++) {
            var e = all[j];
            var eid = normId(e.id);
            var sc = normId(e.startupClass);
            if (sc === target || eid.endsWith("." + target) || eid.indexOf(target) === 0 || target.indexOf(eid) === 0) {
                return e;
            }
        }
        return null;
    }

    // Build unified dock items: pinned apps + any running/open apps not in pinnedIds
    readonly property var dockItems: {
        var toplevels = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        var runningByKey = {}; // normalized key -> { count, focused, address }

        for (var i = 0; i < toplevels.length; i++) {
            var tl = toplevels[i];
            if (!tl) continue;
            var cls = (tl.lastIpcObject && tl.lastIpcObject.class) ? tl.lastIpcObject.class : "";
            var key = normId(cls);
            if (!key) continue;
            if (!runningByKey[key]) {
                runningByKey[key] = { rawClass: cls, count: 0, focused: false, address: tl.address || "" };
            }
            runningByKey[key].count += 1;
            if (tl.activated) {
                runningByKey[key].focused = true;
                runningByKey[key].address = tl.address || runningByKey[key].address;
            }
        }

        function matchRunning(entry, fallbackId) {
            var keys = [];
            if (entry) {
                keys.push(normId(entry.id));
                if (entry.startupClass) keys.push(normId(entry.startupClass));
                var parts = normId(entry.id).split(".");
                if (parts.length > 1) keys.push(parts[parts.length - 1]);
                if (normId(entry.id) === "code-oss") keys.push("code");
                if (normId(entry.id) === "brave-browser") keys.push("brave");
            }
            if (fallbackId) keys.push(normId(fallbackId));

            for (var k = 0; k < keys.length; k++) {
                var rk = keys[k];
                if (rk && runningByKey[rk]) {
                    return { key: rk, info: runningByKey[rk] };
                }
            }
            return null;
        }

        var items = [];
        var matchedRunKeys = {};

        // 1. Pinned apps
        for (var p = 0; p < pinnedIds.length; p++) {
            var pid = pinnedIds[p];
            var pEntry = findDesktopEntry(pid);
            var runMatch = matchRunning(pEntry, pid);
            if (runMatch) matchedRunKeys[runMatch.key] = true;

            items.push({
                id: pid,
                name: pEntry ? (pEntry.name || pid) : pid,
                icon: pEntry ? pEntry.icon : pid,
                entry: pEntry,
                isPinned: true,
                isRunning: !!runMatch,
                isFocused: runMatch ? runMatch.info.focused : false,
                address: runMatch ? runMatch.info.address : ""
            });
        }

        // 2. Open/running apps that aren't pinned
        for (var rKey in runningByKey) {
            if (matchedRunKeys[rKey]) continue;
            var info = runningByKey[rKey];
            var rEntry = findDesktopEntry(info.rawClass);
            // Also check if this entry is already in pinnedIds
            if (rEntry && pinnedIds.indexOf(rEntry.id) !== -1) continue;

            items.push({
                id: rEntry ? rEntry.id : info.rawClass,
                name: rEntry ? (rEntry.name || info.rawClass) : info.rawClass,
                icon: rEntry ? rEntry.icon : rKey,
                entry: rEntry,
                isPinned: false,
                isRunning: true,
                isFocused: info.focused,
                address: info.address
            });
        }

        return items;
    }

    MouseArea {
        anchors.fill: parent
        enabled: quickAppsPanel.isOpen
        onClicked: quickAppsPanel.close()
    }

    Item {
        id: dockWrap

        readonly property int earSize: 18
        readonly property int cornerRadius: 20
        readonly property int bodyWidth: iconsRow.implicitWidth + 28
        readonly property int bodyHeight: 62

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: bodyWidth + earSize * 2
        height: bodyHeight

        focus: quickAppsPanel.isOpen
        Keys.onEscapePressed: quickAppsPanel.close()

        opacity: quickAppsPanel.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: quickAppsPanel.isOpen ? 0 : 72
            Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Bottom concave-ear dock silhouette
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: ThemeDaemon.bgBase

                startX: 0; startY: dockWrap.bodyHeight
                PathQuad { x: dockWrap.earSize; y: dockWrap.bodyHeight - dockWrap.earSize; controlX: dockWrap.earSize; controlY: dockWrap.bodyHeight }
                PathLine { x: dockWrap.earSize; y: dockWrap.cornerRadius }
                PathQuad { x: dockWrap.earSize + dockWrap.cornerRadius; y: 0; controlX: dockWrap.earSize; controlY: 0 }
                PathLine { x: dockWrap.earSize + dockWrap.bodyWidth - dockWrap.cornerRadius; y: 0 }
                PathQuad { x: dockWrap.earSize + dockWrap.bodyWidth; y: dockWrap.cornerRadius; controlX: dockWrap.earSize + dockWrap.bodyWidth; controlY: 0 }
                PathLine { x: dockWrap.earSize + dockWrap.bodyWidth; y: dockWrap.bodyHeight - dockWrap.earSize }
                PathQuad { x: dockWrap.earSize * 2 + dockWrap.bodyWidth; y: dockWrap.bodyHeight; controlX: dockWrap.earSize + dockWrap.bodyWidth; controlY: dockWrap.bodyHeight }
                PathLine { x: 0; y: dockWrap.bodyHeight }
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        RowLayout {
            id: iconsRow
            anchors.centerIn: parent
            spacing: 10

            // Left: All Installed Apps button
            Item {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40

                Rectangle {
                    visible: opacity > 0.01
                    opacity: allBtnMouse.containsMouse ? 1.0 : 0.0
                    anchors.bottom: allAppsBtn.top
                    anchors.bottomMargin: 12
                    anchors.horizontalCenter: allAppsBtn.horizontalCenter
                    width: allTipTxt.implicitWidth + 16
                    height: 24
                    radius: 8
                    color: ThemeDaemon.bgElevated
                    border.color: ThemeDaemon.accent
                    border.width: 1
                    Behavior on opacity { NumberAnimation { duration: 120 } }

                    Text {
                        id: allTipTxt
                        anchors.centerIn: parent
                        text: "All Apps"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                Rectangle {
                    id: allAppsBtn
                    anchors.centerIn: parent
                    width: 40
                    height: 40
                    radius: 12
                    color: allBtnMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: allBtnMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰀻"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 18
                        color: allBtnMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                        Behavior on color { ColorAnimation { duration: 110 } }
                    }

                    MouseArea {
                        id: allBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            quickAppsPanel.close();
                            quickAppsPanel.allAppsRequested();
                        }
                    }
                }
            }

            // Divider line between All Apps button and dock icons
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 22
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                radius: 0.5
                color: ThemeDaemon.border
            }

            // Pinned + Open Apps
            Repeater {
                model: quickAppsPanel.dockItems

                delegate: Item {
                    id: appTile
                    required property var modelData

                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40

                    // Hover tooltip pill above icon
                    Rectangle {
                        visible: opacity > 0.01
                        opacity: appMouse.containsMouse ? 1.0 : 0.0
                        anchors.bottom: appBtn.top
                        anchors.bottomMargin: 12
                        anchors.horizontalCenter: appBtn.horizontalCenter
                        width: tipText.implicitWidth + 16
                        height: 24
                        radius: 8
                        color: ThemeDaemon.bgElevated
                        border.color: ThemeDaemon.accent
                        border.width: 1

                        Behavior on opacity { NumberAnimation { duration: 120 } }

                        Text {
                            id: tipText
                            anchors.centerIn: parent
                            text: appTile.modelData.name + (appTile.modelData.isPinned ? "" : " (Open)")
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }
                    }

                    Rectangle {
                        id: appBtn
                        anchors.centerIn: parent
                        width: 40
                        height: 40
                        radius: 12
                        scale: appMouse.containsMouse ? 1.12 : 1.0
                        color: appTile.modelData.isFocused
                            ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.28)
                            : (appMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill)
                        border.color: (appTile.modelData.isFocused || appMouse.containsMouse)
                            ? ThemeDaemon.accent
                            : ThemeDaemon.borderSoft
                        border.width: 1

                        Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on border.color { ColorAnimation { duration: 110 } }

                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 22
                            source: {
                                var p = Quickshell.iconPath(appTile.modelData.icon, true);
                                return p ? p : Quickshell.iconPath("application-x-executable", true);
                            }
                        }

                        MouseArea {
                            id: appMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    quickAppsPanel.pinToggled(appTile.modelData.id);
                                    return;
                                }
                                quickAppsPanel.close();
                                if (appTile.modelData.isRunning && appTile.modelData.address) {
                                    Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:0x" + appTile.modelData.address.replace(/^0x/, "")]);
                                } else if (appTile.modelData.entry) {
                                    appTile.modelData.entry.execute();
                                } else {
                                    Quickshell.execDetached([appTile.modelData.id]);
                                }
                            }
                        }
                    }

                    // Active / Running indicator dot underneath icon
                    Rectangle {
                        visible: appTile.modelData.isRunning
                        anchors.top: appBtn.bottom
                        anchors.topMargin: 3
                        anchors.horizontalCenter: appBtn.horizontalCenter
                        width: appTile.modelData.isFocused ? 14 : 5
                        height: 3
                        radius: 1.5
                        color: appTile.modelData.isFocused ? ThemeDaemon.accent : ThemeDaemon.textSecondary

                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }
}
