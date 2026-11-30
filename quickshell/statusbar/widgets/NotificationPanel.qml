import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../../daemon/theme"
import "../../daemon/connectivity"
import "../../daemon/system"
import "../../daemon/performance"
import "../../tools"

Scope {
    id: notifRoot

    property bool isOpen: false
    property bool dnd: false
    readonly property int unreadCount: notifServer.trackedNotifications.values ? notifServer.trackedNotifications.values.length : 0

    function open()   { isOpen = true;  }
    function close()  { isOpen = false; }
    function toggle() { isOpen ? close() : open(); }

    // ─── Notification Server ───────────────────────────────────────────────
    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true

        onNotification: notif => {
            notif.tracked = true;
            if (!notifRoot.dnd) {
                notifRoot.pushToast(notif);
            }
        }
    }

    // ─── Toast Stack (up to 3 simultaneous Caelestia-style popups) ─────────
    property var toastList: []

    function pushToast(notif) {
        var next = [notif].concat(toastList);
        if (next.length > 3) next = next.slice(0, 3);
        toastList = next;
    }

    function removeToast(notif) {
        var next = [];
        for (var i = 0; i < toastList.length; i++) {
            if (toastList[i] !== notif) next.push(toastList[i]);
        }
        toastList = next;
    }

    // Helper: resolve notification icon path safely
    function resolveAppIcon(iconStr) {
        if (!iconStr || iconStr.length === 0) return "";
        if (iconStr.startsWith("/") || iconStr.startsWith("file://") || iconStr.startsWith("image://")) {
            return iconStr;
        }
        return Quickshell.iconPath(iconStr, true) || "";
    }

    // ─── Reusable Caelestia-style Notification Card ────────────────────────
    component CaelestiaNotifCard: Rectangle {
        id: cardRoot

        required property var notif
        property bool isPopup: false
        property bool expanded: false
        property bool paused: false

        signal closeRequested()

        readonly property bool hasImage: notif && notif.image && notif.image.length > 0
        readonly property string resolvedIcon: notif ? notifRoot.resolveAppIcon(notif.appIcon) : ""
        readonly property bool hasAppIcon: resolvedIcon.length > 0
        readonly property bool isCritical: notif && notif.urgency === 2
        readonly property bool isLow: notif && notif.urgency === 0

        radius: 14
        color: isCritical
            ? Colors.withAlpha(isPopup ? "d9" : "55", Colors.rawError)
            : (isPopup
                ? (cardHover.hovered ? Colors.withAlpha("f2", Colors.rawSurfaceHigh) : Colors.withAlpha("e6", Colors.rawBg))
                : (cardHover.hovered ? ThemeDaemon.bgHover : ThemeDaemon.bgPill))
        border.color: isCritical ? ThemeDaemon.accentRed : (isPopup ? ThemeDaemon.border : ThemeDaemon.borderSoft)
        border.width: 1

        implicitHeight: innerCol.implicitHeight + 22
        Behavior on implicitHeight { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 120 } }

        HoverHandler {
            id: cardHover
            onHoveredChanged: cardRoot.paused = hovered
        }

        // Auto-expire timer for popup toasts
        Timer {
            id: expireTimer
            interval: 4500
            running: cardRoot.isPopup && !cardRoot.paused
            repeat: false
            onTriggered: cardRoot.closeRequested()
        }

        // Subtle progress bar at bottom for popups
        Rectangle {
            visible: cardRoot.isPopup
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 2
            radius: 1
            color: ThemeDaemon.borderSoft
            clip: true

            Rectangle {
                id: progFill
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width
                color: cardRoot.isCritical ? ThemeDaemon.accentRed : ThemeDaemon.accent

                NumberAnimation on width {
                    from: progFill.parent ? progFill.parent.width : 300
                    to: 0
                    duration: 4500
                    running: cardRoot.isPopup
                    paused: cardRoot.paused
                }
            }
        }

        ColumnLayout {
            id: innerCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 11
            }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // Circular Avatar / App Icon + Badge
                Item {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    Layout.alignment: Qt.AlignTop

                    // Circular base container
                    Rectangle {
                        anchors.fill: parent
                        radius: 19
                        clip: true
                        color: cardRoot.isCritical
                            ? ThemeDaemon.accentRed
                            : (cardRoot.isLow ? ThemeDaemon.bgTrack : Colors.withAlpha("33", Colors.rawSecondary))

                        Image {
                            visible: cardRoot.hasImage
                            anchors.fill: parent
                            source: cardRoot.hasImage ? cardRoot.notif.image : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(48, 48)
                            asynchronous: true
                        }

                        Image {
                            visible: !cardRoot.hasImage && cardRoot.hasAppIcon
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: (!cardRoot.hasImage && cardRoot.hasAppIcon) ? cardRoot.resolvedIcon : ""
                            fillMode: Image.PreserveAspectFit
                            sourceSize: Qt.size(24, 24)
                            asynchronous: true
                        }

                        VectorIcon {
                            visible: !cardRoot.hasImage && !cardRoot.hasAppIcon
                            anchors.centerIn: parent
                            name: "bell"
                            color: cardRoot.isCritical ? ThemeDaemon.bgBase : ThemeDaemon.accentSecondary
                            size: 16
                        }
                    }

                    // Small overlapping app icon badge when notification has an image
                    Rectangle {
                        visible: cardRoot.hasImage && cardRoot.hasAppIcon
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        width: 16
                        height: 16
                        radius: 8
                        color: ThemeDaemon.bgElevated
                        border.color: ThemeDaemon.border
                        border.width: 1

                        Image {
                            anchors.centerIn: parent
                            width: 10
                            height: 10
                            source: (cardRoot.hasImage && cardRoot.hasAppIcon) ? cardRoot.resolvedIcon : ""
                            fillMode: Image.PreserveAspectFit
                            sourceSize: Qt.size(12, 12)
                            asynchronous: true
                        }
                    }
                }

                // Text Content
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    // Top Meta Row: AppName + Expand + Dismiss
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: (cardRoot.notif && cardRoot.notif.appName) ? cardRoot.notif.appName : "Notification"
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        // Expand / Collapse chevron
                        Rectangle {
                            visible: cardRoot.notif && ((cardRoot.notif.body && cardRoot.notif.body.length > 0) || (cardRoot.notif.actions && cardRoot.notif.actions.length > 0))
                            width: 20
                            height: 20
                            radius: 10
                            color: expMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }

                            VectorIcon {
                                anchors.centerIn: parent
                                name: cardRoot.expanded ? "chevron-up" : "chevron-down"
                                color: ThemeDaemon.textSecondary
                                size: 10
                            }

                            MouseArea {
                                id: expMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: cardRoot.expanded = !cardRoot.expanded
                            }
                        }

                        // Dismiss button
                        Rectangle {
                            width: 20
                            height: 20
                            radius: 10
                            color: disMouse.containsMouse ? Colors.withAlpha("40", Colors.rawError) : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: disMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textMuted
                                font.pixelSize: 10
                            }

                            MouseArea {
                                id: disMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: cardRoot.closeRequested()
                            }
                        }
                    }

                    // Summary
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: cardRoot.notif ? (cardRoot.notif.summary || "") : ""
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        wrapMode: cardRoot.expanded ? Text.Wrap : Text.NoWrap
                        elide: cardRoot.expanded ? Text.ElideNone : Text.ElideRight
                    }

                    // Body
                    Text {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: cardRoot.notif ? (cardRoot.notif.body || "") : ""
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        wrapMode: cardRoot.expanded ? Text.Wrap : Text.NoWrap
                        maximumLineCount: cardRoot.expanded ? 10 : 2
                        elide: Text.ElideRight
                    }
                }
            }

            // Action Buttons (M3-style rounded pills)
            Flow {
                visible: cardRoot.notif && cardRoot.notif.actions && cardRoot.notif.actions.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 48
                spacing: 6

                Repeater {
                    model: cardRoot.notif ? cardRoot.notif.actions : []

                    delegate: Rectangle {
                        id: actPill
                        required property var modelData

                        height: 26
                        width: actTxt.implicitWidth + 18
                        radius: 13
                        color: actMouse.containsMouse
                            ? Colors.withAlpha("44", Colors.rawPrimary)
                            : ThemeDaemon.bgHover
                        border.color: ThemeDaemon.borderSoft
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            id: actTxt
                            anchors.centerIn: parent
                            text: actPill.modelData.text
                            color: actMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textBody
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: actMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                actPill.modelData.invoke();
                                cardRoot.closeRequested();
                            }
                        }
                    }
                }
            }
        }
    }

    // ─── Top-Right Stacked Toast Popups ───────────────────────────────────
    PanelWindow {
        id: toastWindow

        visible: notifRoot.toastList.length > 0 && !notifRoot.isOpen
        anchors {
            top: true
            right: true
        }
        implicitWidth: 356
        implicitHeight: toastStackCol.implicitHeight + 16
        color: "transparent"
        exclusiveZone: 0
        focusable: false

        WlrLayershell.namespace: "quickshell-toast"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        ColumnLayout {
            id: toastStackCol
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 6
                rightMargin: 10
            }
            width: 340
            spacing: 8

            Repeater {
                model: notifRoot.toastList

                delegate: CaelestiaNotifCard {
                    required property var modelData
                    Layout.fillWidth: true
                    notif: modelData
                    isPopup: true
                    expanded: true
                    onCloseRequested: notifRoot.removeToast(modelData)
                }
            }
        }
    }

    // ─── Right-Side Notification Center Drawer (Caelestia NotifDock) ───────
    PanelWindow {
        id: sidePanel

        visible: notifRoot.isOpen || slideTranslate.x < 359
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusiveZone: 0
        focusable: notifRoot.isOpen

        WlrLayershell.namespace: "quickshell-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: notifRoot.isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            enabled: notifRoot.isOpen
            onClicked: notifRoot.close()
        }

        Rectangle {
            id: slideIn
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 6
            anchors.bottomMargin: 8
            anchors.rightMargin: 8
            anchors.right: parent.right
            width: 348
            radius: 14
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.borderOuter
            border.width: 1

            transform: Translate {
                id: slideTranslate
                x: notifRoot.isOpen ? 0 : 360
                Behavior on x {
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }
            }

            MouseArea { anchors.fill: parent }
            Keys.onEscapePressed: notifRoot.close()

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // User Profile + Uptime + Power Actions Header Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: userRow.implicitHeight + 18
                    radius: 14
                    color: ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1

                    RowLayout {
                        id: userRow
                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            margins: 10
                        }
                        spacing: 12

                        // Circular User Avatar (~/.face)
                        Item {
                            Layout.preferredWidth: 58
                            Layout.preferredHeight: 58

                            Image {
                                id: avatarImg
                                anchors.fill: parent
                                source: "file://" + Quickshell.env("HOME") + "/.face"
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                visible: false
                            }

                            Rectangle {
                                id: avatarMask
                                anchors.fill: parent
                                radius: 29
                                visible: false
                                layer.enabled: true
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: avatarImg
                                maskEnabled: true
                                maskSource: avatarMask
                                visible: avatarImg.status === Image.Ready
                            }

                            // Fallback avatar if ~/.face missing
                            Rectangle {
                                anchors.fill: parent
                                radius: 29
                                visible: avatarImg.status !== Image.Ready
                                color: Colors.withAlpha("33", Colors.rawPrimary)
                                border.color: ThemeDaemon.border
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: (Quickshell.env("USER") || "U").charAt(0).toUpperCase()
                                    color: ThemeDaemon.accent
                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                    font.pixelSize: 20
                                    font.bold: true
                                }
                            }
                        }

                        // Username + Uptime + Power Action Pill
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                Layout.fillWidth: true
                                text: Quickshell.env("USER") || "user"
                                color: ThemeDaemon.accent
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 15
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "up " + UptimeDaemon.uptimeStr
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 28
                                Layout.topMargin: 2
                                radius: 14
                                color: Colors.withAlpha("66", Colors.rawBg)
                                border.color: ThemeDaemon.borderSoft
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 2

                                    Repeater {
                                        model: [
                                            { icon: "power",     color: ThemeDaemon.accentRed,       cmd: ["systemctl", "poweroff"] },
                                            { icon: "logout",    color: ThemeDaemon.accentPeach,     cmd: ["hyprctl", "dispatch", "exit"] },
                                            { icon: "lock",      color: ThemeDaemon.accent,          cmd: ["sh", "-c", "command -v hyprlock >/dev/null 2>&1 && hyprlock || loginctl lock-session"] },
                                            { icon: "restart",   color: ThemeDaemon.accentSecondary, cmd: ["systemctl", "reboot"] },
                                            { icon: "moon",      color: ThemeDaemon.accentGreen,     cmd: ["systemctl", "suspend"] },
                                            { icon: "hibernate", color: ThemeDaemon.accentTertiary,  cmd: ["systemctl", "hibernate"] }
                                        ]

                                        delegate: Rectangle {
                                            id: pBtn
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 22
                                            radius: 11
                                            color: pMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                                            Behavior on color { ColorAnimation { duration: 100 } }

                                            VectorIcon {
                                                anchors.centerIn: parent
                                                name: pBtn.modelData.icon
                                                color: pBtn.modelData.color
                                                size: 13
                                            }

                                            MouseArea {
                                                id: pMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    var cmd = pBtn.modelData.cmd;
                                                    notifRoot.close();
                                                    Quickshell.execDetached(cmd);
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Caelestia-style Minimal Header: Animated Count + "notifications" / "Notifications"
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 6

                    Text {
                        visible: notifRoot.unreadCount > 0
                        text: notifRoot.unreadCount
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: notifRoot.unreadCount > 0
                            ? (notifRoot.unreadCount === 1 ? "notification" : "notifications")
                            : "Notifications"
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                }

                // Active Screen Recording Banner (shows elapsed time + Stop button)
                Rectangle {
                    visible: ScreenRecorderTool.isRecording
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 10
                    color: Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.16)
                    border.color: Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.45)
                    border.width: 1

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 8
                        }
                        spacing: 8

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: ThemeDaemon.accentRed

                            SequentialAnimation on opacity {
                                running: ScreenRecorderTool.isRecording
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.2; duration: 550 }
                                NumberAnimation { to: 1.0; duration: 550 }
                            }
                        }

                        Text {
                            text: "Recording"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            Layout.fillWidth: true
                        }

                        Text {
                            text: ScreenRecorderTool.formattedTime
                            color: ThemeDaemon.accentRed
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }

                        Rectangle {
                            width: 48
                            height: 22
                            radius: 6
                            color: notifRecStopMouse.containsMouse ? Qt.lighter(ThemeDaemon.accentRed, 1.1) : ThemeDaemon.accentRed

                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: "Stop"
                                color: "#ffffff"
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: notifRecStopMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ScreenRecorderTool.stopRecording()
                            }
                        }
                    }
                }

                // Notification History Container (Caelestia rounded inner bg)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1
                    clip: true

                    ListView {
                        id: notifList
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true
                        spacing: 8
                        model: notifServer.trackedNotifications.values ? notifServer.trackedNotifications.values.slice().reverse() : []
                        verticalLayoutDirection: ListView.TopToBottom

                        ScrollBar.vertical: ScrollBar {
                            id: notifScrollBar
                            width: 4
                            policy: notifList.contentHeight > notifList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                            contentItem: Rectangle {
                                implicitWidth: 3
                                radius: 2
                                color: notifScrollBar.pressed ? ThemeDaemon.accentSecondary : ThemeDaemon.textMuted
                            }
                            background: Item {}
                        }

                        delegate: CaelestiaNotifCard {
                            required property var modelData
                            width: notifList.width - (notifList.contentHeight > notifList.height ? 8 : 0)
                            notif: modelData
                            isPopup: false
                            expanded: false
                            onCloseRequested: {
                                notifRoot.removeToast(modelData);
                                modelData.dismiss();
                            }
                        }
                    }

                    // Caelestia-style Empty State (inside inner bg container)
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: notifRoot.unreadCount === 0
                        spacing: 12

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 64
                            height: 64
                            radius: 32
                            color: Colors.withAlpha("22", Colors.rawOnSurface)
                            border.color: ThemeDaemon.borderSoft
                            border.width: 1

                            VectorIcon {
                                anchors.centerIn: parent
                                name: notifRoot.dnd ? "bell-off" : "bell"
                                color: ThemeDaemon.textMuted
                                size: 28
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: notifRoot.dnd ? "Do Not Disturb is on" : "All up to date!"
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                    }

                    // Caelestia-style Floating Clear All Button (bottom-right inside container)
                    Rectangle {
                        id: floatingClearBtn
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 12
                        width: 40
                        height: 40
                        radius: 20
                        visible: opacity > 0.01
                        opacity: notifRoot.unreadCount > 0 ? 1.0 : 0.0
                        scale: notifRoot.unreadCount > 0 ? 1.0 : 0.5
                        color: floatClearMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.bgElevated
                        border.color: ThemeDaemon.border
                        border.width: 1

                        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰎟"
                            color: floatClearMouse.containsMouse ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 17
                        }

                        MouseArea {
                            id: floatClearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                notifRoot.toastList = [];
                                var list = notifServer.trackedNotifications.values;
                                for (var i = list.length - 1; i >= 0; i--) {
                                    list[i].dismiss();
                                }
                            }
                        }
                    }
                }

                // Brightness Control Pill
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 14
                    color: ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 12
                        }
                        spacing: 10

                        VectorIcon {
                            name: "sun"
                            color: ThemeDaemon.accentYellow
                            size: 15
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 18

                            Rectangle {
                                id: notifBrightTrack
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: notifBrightMouse.pressed ? 8 : 6
                                radius: height / 2
                                color: ThemeDaemon.bgTrack

                                Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    height: parent.height
                                    radius: parent.radius
                                    width: Math.max(0, Math.min(parent.width, parent.width * BrightnessDaemon.brightness / 100))
                                    color: ThemeDaemon.accentYellow

                                    Behavior on width {
                                        enabled: !notifBrightMouse.pressed
                                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                    }
                                }
                            }

                            MouseArea {
                                id: notifBrightMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor

                                function updateFromMouse(mouse) {
                                    var xPos = Math.max(0, Math.min(notifBrightTrack.width, mouse.x));
                                    var pct = Math.round((xPos / notifBrightTrack.width) * 100);
                                    BrightnessDaemon.setBrightness(pct);
                                }

                                onPressed: mouse => updateFromMouse(mouse)
                                onPositionChanged: mouse => {
                                    if (pressed) updateFromMouse(mouse);
                                }
                            }
                        }

                        Text {
                            text: BrightnessDaemon.brightness + "%"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            Layout.preferredWidth: 34
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    WheelHandler {
                        acceptedDevices: PointerDevice.AllPointerTypes
                        onWheel: event => {
                            var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                            if (dy > 0) BrightnessDaemon.stepBrightness(5);
                            else if (dy < 0) BrightnessDaemon.stepBrightness(-5);
                        }
                    }
                }

                // Caelestia-style Bottom Quick Toggles Pill
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    radius: 23
                    color: ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "wifi",  icon: WifiDaemon.enabled ? "wifi" : "wifi-off",             active: WifiDaemon.enabled },
                                { id: "bt",    icon: BluetoothDaemon.powered ? "bluetooth" : "bluetooth-off", active: BluetoothDaemon.powered },
                                { id: "vol",   icon: VolumeDaemon.muted ? "volume-muted" : "volume",       active: !VolumeDaemon.muted },
                                { id: "mic",   icon: MicDaemon.muted ? "mic-off" : "mic",                  active: !MicDaemon.muted },
                                { id: "night", icon: ThemeDaemon.nightLightActive ? "sun" : "moon",        active: ThemeDaemon.nightLightActive },
                                { id: "theme", icon: ThemeDaemon.isDark ? "moon" : "sun",                  active: !ThemeDaemon.isDark },
                                { id: "dnd",   icon: notifRoot.dnd ? "bell-off" : "bell",                  active: notifRoot.dnd }
                            ]

                            delegate: Rectangle {
                                id: qToggle
                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: 16
                                color: modelData.active
                                    ? ThemeDaemon.accent
                                    : (qtMouse.containsMouse ? ThemeDaemon.bgHover : Colors.withAlpha("22", Colors.rawOnSurface))
                                Behavior on color { ColorAnimation { duration: 140 } }

                                VectorIcon {
                                    anchors.centerIn: parent
                                    name: qToggle.modelData.icon
                                    level: 2
                                    color: qToggle.modelData.active ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                                    size: 14
                                }

                                MouseArea {
                                    id: qtMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var id = qToggle.modelData.id;
                                        if (id === "wifi") WifiDaemon.toggle();
                                        else if (id === "bt") BluetoothDaemon.toggle();
                                        else if (id === "vol") VolumeDaemon.toggleMute();
                                        else if (id === "mic") MicDaemon.toggleMute();
                                        else if (id === "night") ThemeDaemon.toggleNightLight();
                                        else if (id === "theme") ThemeDaemon.toggleDarkMode();
                                        else if (id === "dnd") notifRoot.dnd = !notifRoot.dnd;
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
