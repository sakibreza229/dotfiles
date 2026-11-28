import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../../daemon/theme"

Scope {
    id: notifRoot

    property bool isOpen: false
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
            // Push to toast queue
            toastQueue.push(notif);
            toastQueueChanged();
            toastTimer.restart();
        }
    }

    // ─── Toast queue ──────────────────────────────────────────────────────
    property var toastQueue: []

    function popToast() {
        if (toastQueue.length > 0) {
            var next = toastQueue.slice(1);
            toastQueue = next;
            if (toastQueue.length > 0) {
                toastTimer.restart();
            }
        }
    }

    Timer {
        id: toastTimer
        interval: 4000
        repeat: false
        onTriggered: notifRoot.popToast()
    }

    // ─── Toast Popup Window ───────────────────────────────────────────────
    PanelWindow {
        id: toastWindow

        readonly property var current: notifRoot.toastQueue.length > 0 ? notifRoot.toastQueue[0] : null

        visible: current !== null
        anchors {
            top: true
            right: true
        }
        implicitWidth: 340
        implicitHeight: toastCard.implicitHeight + 60
        color: "transparent"
        exclusiveZone: 0
        focusable: false

        WlrLayershell.namespace: "quickshell-toast"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: toastCard
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 50       // below the bar
            anchors.rightMargin: 10
            width: 320

            implicitHeight: toastLayout.implicitHeight + 20
            radius: 12
            color: ThemeDaemon.bgElevated
            border.color: toastWindow.current
                ? (toastWindow.current.urgency === 2 ? "#80f38ba8"
                   : toastWindow.current.urgency === 1 ? "#80f9e2af"
                   : "#4dcba6f7")
                : "#4dcba6f7"
            border.width: 1
            clip: false

            // Slide-in from right + fade
            opacity: toastWindow.current !== null ? 1.0 : 0.0
            transform: Translate {
                x: toastWindow.current !== null ? 0 : 60
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            }

            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // Progress bar (timeout indicator)
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottomMargin: 0
                anchors.leftMargin: 1
                anchors.rightMargin: 1
                height: 3
                radius: 2
                color: ThemeDaemon.border
                clip: true

                Rectangle {
                    id: progressBar
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width
                    radius: 2
                    color: toastWindow.current
                        ? (toastWindow.current.urgency === 2 ? ThemeDaemon.accentRed
                           : toastWindow.current.urgency === 1 ? ThemeDaemon.accentYellow
                           : ThemeDaemon.accentSecondary)
                        : ThemeDaemon.accentSecondary

                    NumberAnimation on width {
                        id: progressAnim
                        from: toastCard.width
                        to: 0
                        duration: 4000
                        running: toastWindow.current !== null
                        onStarted: progressBar.width = toastCard.width
                    }
                }
            }

            ColumnLayout {
                id: toastLayout
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 12
                    bottomMargin: 14
                }
                spacing: 5

                // App row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    Image {
                        visible: toastWindow.current && (toastWindow.current.image !== "" || toastWindow.current.appIcon !== "")
                        width: 20
                        height: 20
                        source: toastWindow.current
                            ? (toastWindow.current.image !== "" ? toastWindow.current.image
                               : toastWindow.current.appIcon !== "" ? ("image://icon/" + toastWindow.current.appIcon)
                               : "")
                            : ""
                        fillMode: Image.PreserveAspectFit
                        sourceSize: Qt.size(20, 20)
                        asynchronous: true
                        layer.enabled: true
                        layer.effect: null
                    }

                    Text {
                        text: toastWindow.current ? toastWindow.current.appName : ""
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    // Dismiss button
                    Rectangle {
                        width: 20
                        height: 20
                        radius: 4
                        color: toastDismissMouse.containsMouse ? "#40f38ba8" : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: toastDismissMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textMuted
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: toastDismissMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                toastTimer.stop();
                                notifRoot.popToast();
                            }
                        }
                    }
                }

                // Summary
                Text {
                    visible: toastWindow.current && toastWindow.current.summary !== ""
                    text: toastWindow.current ? toastWindow.current.summary : ""
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                // Body
                Text {
                    visible: toastWindow.current && toastWindow.current.body !== ""
                    text: toastWindow.current ? toastWindow.current.body : ""
                    color: ThemeDaemon.textSecondary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                // Action buttons
                Flow {
                    visible: toastWindow.current && toastWindow.current.actions.length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: toastWindow.current ? toastWindow.current.actions : []

                        Rectangle {
                            id: toastAction
                            required property var modelData

                            height: 24
                            width: toastActLbl.implicitWidth + 16
                            radius: 5
                            color: toastActMouse.containsMouse ? "#6689b4fa" : "#3389b4fa"
                            border.color: "#4d89b4fa"
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                id: toastActLbl
                                anchors.centerIn: parent
                                text: toastAction.modelData.text
                                color: "#ffffff"
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                id: toastActMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    toastAction.modelData.invoke();
                                    toastTimer.stop();
                                    notifRoot.popToast();
                                }
                            }
                        }
                    }
                }
            }

            // Hover pauses auto-dismiss
            HoverHandler {
                onHoveredChanged: {
                    if (hovered) {
                        toastTimer.stop();
                        progressAnim.stop();
                    } else if (toastWindow.current !== null) {
                        toastTimer.restart();
                        progressAnim.restart();
                    }
                }
            }
        }
    }

    // ─── Sidebar Panel Window ─────────────────────────────────────────────
    PanelWindow {
        id: sidePanel

        visible: notifRoot.isOpen || slideTranslate.x < 339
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
            anchors.topMargin: 46
            anchors.bottomMargin: 8
            anchors.rightMargin: 8
            anchors.right: parent.right
            width: 320
            radius: 12
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.border
            border.width: 1

            transform: Translate {
                id: slideTranslate
                x: notifRoot.isOpen ? 0 : 340
                Behavior on x {
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
            }

            MouseArea { anchors.fill: parent }
            Keys.onEscapePressed: notifRoot.close()

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Notifications"
                        color: "#ffffff"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Rectangle {
                        visible: notifRoot.unreadCount > 0
                        Layout.preferredHeight: 18
                        Layout.preferredWidth: countLbl.implicitWidth + 10
                        radius: 5
                        color: "#4dcba6f7"

                        Text {
                            id: countLbl
                            anchors.centerIn: parent
                            text: notifRoot.unreadCount
                            color: ThemeDaemon.accentSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: notifRoot.unreadCount > 0
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: clearLbl.implicitWidth + 12
                        radius: 6
                        color: clearAllMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            id: clearLbl
                            anchors.centerIn: parent
                            text: "Clear all"
                            color: ThemeDaemon.accentRed
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: clearAllMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var list = notifServer.trackedNotifications.values;
                                for (var i = list.length - 1; i >= 0; i--) {
                                    list[i].dismiss();
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: ThemeDaemon.border
                }

                ListView {
                    id: notifList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: notifServer.trackedNotifications
                    verticalLayoutDirection: ListView.BottomToTop

                    ScrollBar.vertical: ScrollBar {
                        id: notifScrollBar
                        width: 4
                        policy: notifList.contentHeight > notifList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                        contentItem: Rectangle {
                            implicitWidth: 3
                            radius: 2
                            color: notifScrollBar.pressed ? ThemeDaemon.accentSecondary : "#585b70"
                        }
                        background: Item {}
                    }

                    delegate: Rectangle {
                        id: notifCard
                        required property var modelData
                        required property int index

                        readonly property var notif: modelData

                        width: notifList.width - (notifList.contentHeight > notifList.height ? 8 : 0)
                        height: notifContent.implicitHeight + 16
                        radius: 8
                        color: cardMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill
                        border.color: notif.urgency === 2 ? "#66f38ba8"
                                    : notif.urgency === 1 ? "#66f9e2af"
                                    : ThemeDaemon.border
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 100 } }

                        Rectangle {
                            id: dismissBtn
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 6
                            width: 18; height: 18
                            radius: 4
                            color: dismissMouse.containsMouse ? "#40f38ba8" : "transparent"
                            z: 10
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: dismissMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textMuted
                                font.pixelSize: 10
                            }

                            MouseArea {
                                id: dismissMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: notifCard.notif.dismiss()
                            }
                        }

                        ColumnLayout {
                            id: notifContent
                            anchors {
                                top: parent.top
                                left: parent.left
                                right: dismissBtn.left
                                margins: 10
                            }
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    width: 20; height: 20
                                    radius: 4
                                    color: "transparent"
                                    visible: notifCard.notif.appIcon !== "" || notifCard.notif.image !== ""

                                    Image {
                                        anchors.fill: parent
                                        source: notifCard.notif.image !== "" ? notifCard.notif.image
                                              : (notifCard.notif.appIcon !== "" ? ("image://icon/" + notifCard.notif.appIcon) : "")
                                        fillMode: Image.PreserveAspectFit
                                        sourceSize: Qt.size(20, 20)
                                        asynchronous: true
                                    }
                                }

                                Text {
                                    text: notifCard.notif.appName
                                    color: ThemeDaemon.textSecondary
                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            Text {
                                visible: text !== ""
                                text: notifCard.notif.summary
                                color: "#ffffff"
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }

                            Text {
                                visible: text !== ""
                                text: notifCard.notif.body
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }

                            Flow {
                                visible: notifCard.notif.actions.length > 0
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: notifCard.notif.actions

                                    Rectangle {
                                        id: actionBtn
                                        required property var modelData

                                        height: 24
                                        width: actionLbl.implicitWidth + 16
                                        radius: 5
                                        color: actionMouse.containsMouse ? "#6689b4fa" : "#3389b4fa"
                                        border.color: "#4d89b4fa"
                                        border.width: 1
                                        Behavior on color { ColorAnimation { duration: 100 } }

                                        Text {
                                            id: actionLbl
                                            anchors.centerIn: parent
                                            text: actionBtn.modelData.text
                                            color: "#ffffff"
                                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                        }

                                        MouseArea {
                                            id: actionMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: actionBtn.modelData.invoke()
                                        }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            z: -1
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: notifRoot.unreadCount === 0
                        text: "No notifications"
                        color: "#585b70"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
