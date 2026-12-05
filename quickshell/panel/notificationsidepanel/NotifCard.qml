import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"
import "../../tools"
import "../../statusbar/widgets"
import ".."

Rectangle {
    id: cardRoot

    required property var notif
    property bool isPopup: false
    property bool expanded: false
    property bool paused: false

    signal closeRequested()

    function resolveAppIcon(iconStr) {
        if (!iconStr || iconStr.length === 0) return "";
        if (iconStr.startsWith("/") || iconStr.startsWith("file://") || iconStr.startsWith("image://")) {
            return iconStr;
        }
        return Quickshell.iconPath(iconStr, true) || "";
    }

    readonly property bool hasImage: notif && notif.image && notif.image.length > 0
    readonly property string resolvedIcon: notif ? resolveAppIcon(notif.appIcon) : ""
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

    Timer {
        id: expireTimer
        interval: 4500
        running: cardRoot.isPopup && !cardRoot.paused
        repeat: false
        onTriggered: cardRoot.closeRequested()
    }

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

            Item {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                Layout.alignment: Qt.AlignTop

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

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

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
                            if (cardRoot.notif && cardRoot.notif.appName === "Screenshot" && actPill.modelData.text === "Save") {
                                ScreenshotTool.saveLastCapture();
                            }
                            actPill.modelData.invoke();
                            cardRoot.closeRequested();
                        }
                    }
                }
            }
        }
    }
}
