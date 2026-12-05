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
import "../../tools"
import "../../statusbar/widgets"
import ".."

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

                delegate: NotifCard {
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

        visible: notifRoot.isOpen || slideTranslate.x < 395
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

                // Header: "Notifications" + Circular Count Badge  ...  Bell (DND) + Clear All Icon
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    Text {
                        text: "Notifications"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        visible: notifRoot.unreadCount > 0
                        width: Math.max(20, countBadgeTxt.implicitWidth + 10)
                        height: 20
                        radius: 10
                        color: ThemeDaemon.bgHover

                        Text {
                            id: countBadgeTxt
                            anchors.centerIn: parent
                            text: notifRoot.unreadCount
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Bell / DND Toggle Button
                    Rectangle {
                        width: 26
                        height: 26
                        radius: 8
                        color: bellHdrMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        VectorIcon {
                            anchors.centerIn: parent
                            name: notifRoot.dnd ? "bell-off" : "bell"
                            color: notifRoot.dnd
                                ? ThemeDaemon.accentRed
                                : (bellHdrMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textSecondary)
                            size: 15
                        }

                        MouseArea {
                            id: bellHdrMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: notifRoot.dnd = !notifRoot.dnd
                        }
                    }

                    // Clear All (staggered 3-line icon)
                    Rectangle {
                        width: 26
                        height: 26
                        radius: 8
                        opacity: notifRoot.unreadCount > 0 ? 1.0 : 0.35
                        color: clearHdrMouse.containsMouse && notifRoot.unreadCount > 0 ? ThemeDaemon.bgHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: 2.5

                            Rectangle {
                                width: 13
                                height: 1.8
                                radius: 1
                                anchors.right: parent.right
                                color: clearHdrMouse.containsMouse && notifRoot.unreadCount > 0 ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            }
                            Rectangle {
                                width: 10
                                height: 1.8
                                radius: 1
                                anchors.right: parent.right
                                color: clearHdrMouse.containsMouse && notifRoot.unreadCount > 0 ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            }
                            Rectangle {
                                width: 7
                                height: 1.8
                                radius: 1
                                anchors.right: parent.right
                                color: clearHdrMouse.containsMouse && notifRoot.unreadCount > 0 ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            }
                        }

                        MouseArea {
                            id: clearHdrMouse
                            anchors.fill: parent
                            enabled: notifRoot.unreadCount > 0
                            hoverEnabled: true
                            cursorShape: notifRoot.unreadCount > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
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

                // Active Screen Recording Banner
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
                                NumberAnimation { to: 0.25; duration: 550 }
                                NumberAnimation { to: 1.0; duration: 550 }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Recording  " + ScreenRecorderTool.formattedTime
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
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

                // Notification History Container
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

                        delegate: NotifCard {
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

                    // Empty State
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

                // Material 3 Sliders (Brightness + Volume)
                NotifSliders {}

                // Wi-Fi, Bluetooth, DND & Night Light Cards
                NotifQuickCards {
                    dnd: notifRoot.dnd
                    onToggleDnd: notifRoot.dnd = !notifRoot.dnd
                }

                // 2x6 Quick Toggles Grid
                NotifQuickGrid {
                    dnd: notifRoot.dnd
                    awakeActive: notifRoot.awakeActive
                    onToggleDnd: notifRoot.dnd = !notifRoot.dnd
                    onToggleAwake: notifRoot.awakeActive = !notifRoot.awakeActive
                    onClosePanel: notifRoot.close()
                }
            }
        }
    }
}
