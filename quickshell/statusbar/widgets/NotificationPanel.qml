import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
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
    onIsOpenChanged: ThemeDaemon.notificationPanelOpen = isOpen
    property bool dnd: false
    property bool awakeActive: false
    readonly property int unreadCount: notifServer.trackedNotifications.values ? notifServer.trackedNotifications.values.length : 0

    Process {
        id: notifAwakeProc
        command: ["systemd-inhibit", "--what=idle", "--who=Quickshell", "--why=Caffeine mode", "sleep", "infinity"]
        running: notifRoot.awakeActive
    }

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

        visible: notifRoot.isOpen || slideTranslate.x < 399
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

        Item {
            id: slideIn
            readonly property int earSize: 18
            readonly property int cornerRadius: 20
            readonly property int bodyWidth: 388
            readonly property int bodyHeight: Math.max(200, height - earSize * 2)

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: bodyWidth

            transform: Translate {
                id: slideTranslate
                x: notifRoot.isOpen ? 0 : 400
                Behavior on x {
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }
            }

            // Right-edge concave-ear dock silhouette matching PowerPanel
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 0
                    strokeColor: "transparent"
                    fillColor: ThemeDaemon.bgBase

                    startX: slideIn.bodyWidth
                    startY: 0

                    PathQuad {
                        x: slideIn.bodyWidth - slideIn.earSize
                        y: slideIn.earSize
                        controlX: slideIn.bodyWidth
                        controlY: slideIn.earSize
                    }
                    PathLine {
                        x: slideIn.cornerRadius
                        y: slideIn.earSize
                    }
                    PathQuad {
                        x: 0
                        y: slideIn.earSize + slideIn.cornerRadius
                        controlX: 0
                        controlY: slideIn.earSize
                    }
                    PathLine {
                        x: 0
                        y: slideIn.earSize + slideIn.bodyHeight - slideIn.cornerRadius
                    }
                    PathQuad {
                        x: slideIn.cornerRadius
                        y: slideIn.earSize + slideIn.bodyHeight
                        controlX: 0
                        controlY: slideIn.earSize + slideIn.bodyHeight
                    }
                    PathLine {
                        x: slideIn.bodyWidth - slideIn.earSize
                        y: slideIn.earSize + slideIn.bodyHeight
                    }
                    PathQuad {
                        x: slideIn.bodyWidth
                        y: slideIn.earSize * 2 + slideIn.bodyHeight
                        controlX: slideIn.bodyWidth
                        controlY: slideIn.earSize + slideIn.bodyHeight
                    }
                    PathLine {
                        x: slideIn.bodyWidth
                        y: 0
                    }
                }

                // Top border (20% dynamic ThemeDaemon.border)
                ShapePath {
                    strokeWidth: 1
                    strokeColor: ThemeDaemon.border
                    fillColor: "transparent"

                    startX: slideIn.bodyWidth
                    startY: 0
                    PathQuad {
                        x: slideIn.bodyWidth - slideIn.earSize
                        y: slideIn.earSize
                        controlX: slideIn.bodyWidth
                        controlY: slideIn.earSize
                    }
                    PathLine {
                        x: slideIn.cornerRadius
                        y: slideIn.earSize
                    }
                    PathQuad {
                        x: 0.5
                        y: slideIn.earSize + slideIn.cornerRadius
                        controlX: 0.5
                        controlY: slideIn.earSize
                    }
                }

                // Left & bottom borders (6% dynamic)
                ShapePath {
                    strokeWidth: 1
                    strokeColor: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.06)
                    fillColor: "transparent"

                    startX: 0.5
                    startY: slideIn.earSize + slideIn.cornerRadius
                    PathLine {
                        x: 0.5
                        y: slideIn.earSize + slideIn.bodyHeight - slideIn.cornerRadius
                    }
                    PathQuad {
                        x: slideIn.cornerRadius
                        y: slideIn.earSize + slideIn.bodyHeight
                        controlX: 0.5
                        controlY: slideIn.earSize + slideIn.bodyHeight
                    }
                    PathLine {
                        x: slideIn.bodyWidth - slideIn.earSize
                        y: slideIn.earSize + slideIn.bodyHeight
                    }
                    PathQuad {
                        x: slideIn.bodyWidth
                        y: slideIn.earSize * 2 + slideIn.bodyHeight
                        controlX: slideIn.bodyWidth
                        controlY: slideIn.earSize + slideIn.bodyHeight
                    }
                }
            }

            MouseArea { anchors.fill: parent }
            Keys.onEscapePressed: notifRoot.close()

            ColumnLayout {
                anchors {
                    fill: parent
                    topMargin: slideIn.earSize + 14
                    bottomMargin: slideIn.earSize + 14
                    leftMargin: 14
                    rightMargin: 14
                }
                spacing: 10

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

                    Text {
                        visible: notifRoot.unreadCount > 0
                        text: "Clear"
                        color: clearHdrMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textMuted
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium

                        Behavior on color { ColorAnimation { duration: 100 } }

                        MouseArea {
                            id: clearHdrMouse
                            anchors.fill: parent
                            anchors.margins: -4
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
                            policy: notifList.contentHeight > notifList.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                            contentItem: Rectangle {
                                implicitWidth: 4
                                radius: 2
                                color: (notifScrollBar.pressed || notifScrollBar.hovered)
                                    ? ThemeDaemon.accent
                                    : Qt.rgba(ThemeDaemon.textMuted.r, ThemeDaemon.textMuted.g, ThemeDaemon.textMuted.b, 0.75)
                                Behavior on color { ColorAnimation { duration: 120 } }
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

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 200
                            implicitHeight: 88

                            Image {
                                id: dinoImage
                                anchors.fill: parent
                                source: Qt.resolvedUrl("../../assets/dino.png")
                                sourceSize: Qt.size(400, 176)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: dinoImage
                                source: dinoImage
                                brightness: 1.0
                                colorization: 1.0
                                colorizationColor: "#ffffff"
                                opacity: 0.7
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: notifRoot.dnd ? "Do Not Disturb is on" : "No notifications"
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                    }
                }

                // ─── Material 3 Sliders (Brightness + Volume) ──────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Brightness Slider Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        VectorIcon {
                            name: "sun"
                            color: ThemeDaemon.accent
                            size: 16
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 28

                            Rectangle {
                                id: notifBrightTrack
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 20
                                radius: 10
                                color: ThemeDaemon.bgPill

                                Rectangle {
                                    height: parent.height
                                    radius: 10
                                    width: Math.max(10, Math.min(parent.width - 6, (parent.width - 6) * BrightnessDaemon.brightness / 100))
                                    color: ThemeDaemon.accent

                                    Behavior on width {
                                        enabled: !notifBrightMouse.pressed
                                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                    }
                                }
                            }

                            // Vertical thumb bar
                            Rectangle {
                                x: Math.max(0, Math.min(parent.width - width, (parent.width - 6) * BrightnessDaemon.brightness / 100 + 2))
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: 26
                                radius: 1.5
                                color: ThemeDaemon.accent

                                Behavior on x {
                                    enabled: !notifBrightMouse.pressed
                                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                }
                            }

                            MouseArea {
                                id: notifBrightMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor

                                function updateFromMouse(mouse) {
                                    var xPos = Math.max(0, Math.min(parent.width, mouse.x));
                                    BrightnessDaemon.setBrightness(Math.round((xPos / parent.width) * 100));
                                }

                                onPressed: mouse => updateFromMouse(mouse)
                                onPositionChanged: mouse => { if (pressed) updateFromMouse(mouse); }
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

                        Text {
                            text: BrightnessDaemon.brightness + "%"
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            Layout.preferredWidth: 36
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    // Volume Slider Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 18
                            height: 18
                            color: "transparent"

                            VectorIcon {
                                anchors.centerIn: parent
                                name: VolumeDaemon.muted ? "volume-muted" : "volume"
                                level: VolumeDaemon.volume > 50 ? 2 : 1
                                color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent
                                size: 16
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: VolumeDaemon.toggleMute()
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 28

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 20
                                radius: 10
                                color: ThemeDaemon.bgPill

                                Rectangle {
                                    height: parent.height
                                    radius: 10
                                    width: VolumeDaemon.muted ? 0 : Math.max(10, Math.min(parent.width - 6, (parent.width - 6) * VolumeDaemon.volume / 100))
                                    color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent

                                    Behavior on width {
                                        enabled: !notifVolMouse.pressed
                                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                    }
                                }
                            }

                            // Vertical thumb bar
                            Rectangle {
                                x: VolumeDaemon.muted ? 2 : Math.max(0, Math.min(parent.width - width, (parent.width - 6) * VolumeDaemon.volume / 100 + 2))
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: 26
                                radius: 1.5
                                color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent

                                Behavior on x {
                                    enabled: !notifVolMouse.pressed
                                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                }
                            }

                            MouseArea {
                                id: notifVolMouse
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor

                                function updateFromMouse(mouse) {
                                    var xPos = Math.max(0, Math.min(parent.width, mouse.x));
                                    VolumeDaemon.setVolume(Math.round((xPos / parent.width) * 100));
                                }

                                onPressed: mouse => updateFromMouse(mouse)
                                onPositionChanged: mouse => { if (pressed) updateFromMouse(mouse); }
                            }

                            WheelHandler {
                                acceptedDevices: PointerDevice.AllPointerTypes
                                onWheel: event => {
                                    var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                                    if (dy > 0) VolumeDaemon.stepVolume(5);
                                    else if (dy < 0) VolumeDaemon.stepVolume(-5);
                                }
                            }
                        }

                        Text {
                            text: VolumeDaemon.muted ? "Mute" : (VolumeDaemon.volume + "%")
                            color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            Layout.preferredWidth: 36
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }

                // ─── Wi-Fi & Bluetooth Connectivity Cards ──────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 68
                    radius: 24
                    color: ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 6

                        // Wi-Fi Pill
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 20
                            color: WifiDaemon.enabled
                                ? (wifiCardMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent)
                                : (wifiCardMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

                            Behavior on color { ColorAnimation { duration: 130 } }

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 14
                                    rightMargin: 12
                                }
                                spacing: 10

                                VectorIcon {
                                    name: WifiDaemon.enabled ? "wifi" : "wifi-off"
                                    level: WifiDaemon.connected ? 3 : 1
                                    color: WifiDaemon.enabled ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                                    size: 18
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: "Wi-Fi"
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: WifiDaemon.enabled ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: WifiDaemon.connected && WifiDaemon.activeSsid.length > 0
                                            ? WifiDaemon.activeSsid
                                            : (WifiDaemon.enabled ? "Disconnected" : "Off")
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        color: WifiDaemon.enabled ? Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.8) : ThemeDaemon.textMuted
                                    }
                                }

                                Text {
                                    text: "›"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                    color: WifiDaemon.enabled ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                                }
                            }

                            MouseArea {
                                id: wifiCardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WifiDaemon.toggle()
                            }
                        }

                        // Bluetooth Pill
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 20
                            color: BluetoothDaemon.powered
                                ? (btCardMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent)
                                : (btCardMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

                            Behavior on color { ColorAnimation { duration: 130 } }

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 14
                                    rightMargin: 12
                                }
                                spacing: 10

                                VectorIcon {
                                    name: BluetoothDaemon.powered ? "bluetooth" : "bluetooth-off"
                                    color: BluetoothDaemon.powered ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                                    size: 18
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: "Bluetooth"
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: BluetoothDaemon.powered ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: BluetoothDaemon.connected
                                            ? "Connected"
                                            : (BluetoothDaemon.powered ? "Not connected" : "Off")
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        color: BluetoothDaemon.powered ? Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.8) : ThemeDaemon.textMuted
                                    }
                                }

                                Text {
                                    text: "›"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 15
                                    color: BluetoothDaemon.powered ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                                }
                            }

                            MouseArea {
                                id: btCardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothDaemon.toggle()
                            }
                        }
                    }
                }

                // ─── 2x6 Quick Toggles Grid ────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: quickGrid.implicitHeight + 20
                    radius: 20
                    color: ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1

                    GridLayout {
                        id: quickGrid
                        anchors.fill: parent
                        anchors.margins: 10
                        columns: 6
                        rowSpacing: 10
                        columnSpacing: 6

                        Repeater {
                            model: [
                                { id: "dnd",     label: "Silence", icon: notifRoot.dnd ? "bell-off" : "bell",           active: notifRoot.dnd },
                                { id: "awake",   label: "Awake",   icon: "coffee",                                      active: notifRoot.awakeActive },
                                { id: "dark",    label: "Dark",    icon: "moon",                                        active: ThemeDaemon.isDark },
                                { id: "night",   label: "Night",   icon: "sun",                                         active: ThemeDaemon.nightLightActive },
                                { id: "mic",     label: "Mic",     icon: MicDaemon.muted ? "mic-off" : "mic",           active: !MicDaemon.muted },
                                { id: "theme",   label: "Theme",   icon: "balance",                                     active: false },
                                { id: "capture", label: "Capture", icon: "screenshot",                                  active: false },
                                { id: "record",  label: "Record",  icon: "record",                                      active: ScreenRecorderTool.isRecording },
                                { id: "picker",  label: "Picker",  icon: "colorpicker",                                 active: false },
                                { id: "emoji",   label: "Emoji",   icon: "emoji",                                       active: false },
                                { id: "timer",   label: "Timer",   icon: "clock",                                       active: false },
                                { id: "clip",    label: "Clip",    icon: "clipboard",                                   active: false }
                            ]

                            delegate: ColumnLayout {
                                id: gridTile
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 42
                                    height: 42
                                    radius: 13
                                    color: gridTile.modelData.active
                                        ? ThemeDaemon.accent
                                        : (gtMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    VectorIcon {
                                        anchors.centerIn: parent
                                        name: gridTile.modelData.icon
                                        color: gridTile.modelData.active ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                                        size: 16
                                    }

                                    MouseArea {
                                        id: gtMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var id = gridTile.modelData.id;
                                            if (id === "dnd") notifRoot.dnd = !notifRoot.dnd;
                                            else if (id === "awake") notifRoot.awakeActive = !notifRoot.awakeActive;
                                            else if (id === "dark") ThemeDaemon.toggleDarkMode();
                                            else if (id === "night") ThemeDaemon.toggleNightLight();
                                            else if (id === "mic") MicDaemon.toggleMute();
                                            else if (id === "theme") { notifRoot.close(); Quickshell.execDetached(["quickshell", "ipc", "call", "theme", "toggle"]); }
                                            else if (id === "capture") { notifRoot.close(); ScreenshotTool.captureRegion(); }
                                            else if (id === "record") { notifRoot.close(); ScreenRecorderTool.toggle(); }
                                            else if (id === "picker") { notifRoot.close(); ColorPickerTool.toggle(); }
                                            else if (id === "emoji") { notifRoot.close(); EmojiTool.toggle(); }
                                            else if (id === "timer") { notifRoot.close(); TimerTool.toggle(); }
                                            else if (id === "clip") { notifRoot.close(); ClipboardTool.toggle(); }
                                        }
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: gridTile.modelData.label
                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                    font.pixelSize: 9
                                    color: ThemeDaemon.textSecondary
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
