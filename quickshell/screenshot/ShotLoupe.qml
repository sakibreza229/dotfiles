import QtQuick
import "../daemon/theme"

Rectangle {
    id: loupeRoot

    property string freezeSource: ""
    property real cursorX: 0
    property real cursorY: 0
    property real screenW: 1920
    property real screenH: 1080
    property bool active: false
    property string labelText: ""

    visible: active && freezeSource.length > 0
    width: 112
    height: 112
    radius: 56
    clip: true
    color: ThemeDaemon.bgBase
    border.color: ThemeDaemon.accent
    border.width: 2

    x: (cursorX + 24 + width > screenW) ? (cursorX - width - 20) : (cursorX + 24)
    y: (cursorY + 24 + height > screenH) ? (cursorY - height - 20) : (cursorY + 24)

    readonly property real zoom: 3.0

    Image {
        source: loupeRoot.freezeSource
        cache: false
        width: loupeRoot.screenW * loupeRoot.zoom
        height: loupeRoot.screenH * loupeRoot.zoom
        x: loupeRoot.width / 2 - loupeRoot.cursorX * loupeRoot.zoom
        y: loupeRoot.height / 2 - loupeRoot.cursorY * loupeRoot.zoom
        smooth: false
        fillMode: Image.Stretch
    }

    // Crosshair lines
    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: 1
        color: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.55)
    }
    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: parent.height
        color: Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.55)
    }
    Rectangle {
        anchors.centerIn: parent
        width: 6
        height: 6
        radius: 3
        color: "transparent"
        border.color: "#ffffff"
        border.width: 1.5
    }

    // Coordinates pill at bottom of loupe
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        width: coordTxt.implicitWidth + 12
        height: 18
        radius: 9
        color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.88)

        Text {
            id: coordTxt
            anchors.centerIn: parent
            text: loupeRoot.labelText.length > 0
                ? loupeRoot.labelText
                : (Math.round(loupeRoot.cursorX) + "," + Math.round(loupeRoot.cursorY))
            color: ThemeDaemon.textPrimary
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 9
            font.weight: Font.DemiBold
        }
    }
}
