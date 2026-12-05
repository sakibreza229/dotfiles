import QtQuick
import "../daemon/theme"

Item {
    id: frameRoot

    property real selX: 0
    property real selY: 0
    property real selW: 0
    property real selH: 0
    property bool active: false
    property bool showHandles: true
    property bool showDim: true

    anchors.fill: parent

    // 4-sided dimmed scrim around selection
    Rectangle {
        visible: frameRoot.active && frameRoot.showDim
        x: 0; y: 0
        width: parent.width
        height: Math.max(0, frameRoot.selY)
        color: Qt.rgba(0, 0, 0, 0.54)
    }
    Rectangle {
        visible: frameRoot.active && frameRoot.showDim
        x: 0; y: frameRoot.selY + frameRoot.selH
        width: parent.width
        height: Math.max(0, parent.height - (frameRoot.selY + frameRoot.selH))
        color: Qt.rgba(0, 0, 0, 0.54)
    }
    Rectangle {
        visible: frameRoot.active && frameRoot.showDim
        x: 0; y: frameRoot.selY
        width: Math.max(0, frameRoot.selX)
        height: frameRoot.selH
        color: Qt.rgba(0, 0, 0, 0.54)
    }
    Rectangle {
        visible: frameRoot.active && frameRoot.showDim
        x: frameRoot.selX + frameRoot.selW; y: frameRoot.selY
        width: Math.max(0, parent.width - (frameRoot.selX + frameRoot.selW))
        height: frameRoot.selH
        color: Qt.rgba(0, 0, 0, 0.54)
    }

    // Subtle edge guide lines
    Rectangle {
        visible: frameRoot.active && frameRoot.showHandles
        x: 0; y: frameRoot.selY
        width: parent.width; height: 1
        color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.14)
    }
    Rectangle {
        visible: frameRoot.active && frameRoot.showHandles
        x: 0; y: frameRoot.selY + frameRoot.selH
        width: parent.width; height: 1
        color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.14)
    }
    Rectangle {
        visible: frameRoot.active && frameRoot.showHandles
        x: frameRoot.selX; y: 0
        width: 1; height: parent.height
        color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.14)
    }
    Rectangle {
        visible: frameRoot.active && frameRoot.showHandles
        x: frameRoot.selX + frameRoot.selW; y: 0
        width: 1; height: parent.height
        color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.14)
    }

    // Selection border + 8 handles + size chip
    Item {
        visible: frameRoot.active
        x: frameRoot.selX
        y: frameRoot.selY
        width: frameRoot.selW
        height: frameRoot.selH

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.color: ThemeDaemon.accent
            border.width: 2
        }

        // Top-left size chip
        Rectangle {
            visible: frameRoot.selW > 96 && frameRoot.selH > 34
            x: 10
            y: 10
            width: dimTxt.implicitWidth + 16
            height: 24
            radius: 12
            color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.88)
            border.color: ThemeDaemon.borderSoft
            border.width: 1

            Text {
                id: dimTxt
                anchors.centerIn: parent
                text: Math.round(frameRoot.selW) + " × " + Math.round(frameRoot.selH)
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }

        // 8 Resize Handles
        Repeater {
            model: frameRoot.showHandles ? [
                { rx: 0.0, ry: 0.0 },
                { rx: 0.5, ry: 0.0 },
                { rx: 1.0, ry: 0.0 },
                { rx: 1.0, ry: 0.5 },
                { rx: 1.0, ry: 1.0 },
                { rx: 0.5, ry: 1.0 },
                { rx: 0.0, ry: 1.0 },
                { rx: 0.0, ry: 0.5 }
            ] : []

            delegate: Rectangle {
                required property var modelData
                x: parent.width * modelData.rx - width / 2
                y: parent.height * modelData.ry - height / 2
                width: 10
                height: 10
                radius: 5
                color: ThemeDaemon.accent
                border.color: ThemeDaemon.bgBase
                border.width: 2
            }
        }
    }
}
