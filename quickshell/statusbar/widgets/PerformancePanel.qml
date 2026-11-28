import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell

PanelWindow {
    id: perfPanel

    property bool isOpen: false
    property var screenRef: null
    property string wallpaperSource: ""
    property real anchorX: 12
    property var metricsModel: []
    readonly property bool cardHovered: cardHover.hovered

    screen: screenRef
    visible: isOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: false
    exclusiveZone: 0

    function open() {
        isOpen = true;
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    // Click outside panel to close
    MouseArea {
        anchors.fill: parent
        enabled: perfPanel.isOpen
        onClicked: perfPanel.close()
    }

    // Rounded-corner frosted-glass blur matching statusbar
    Item {
        id: panelBlurSourceBox
        anchors.fill: card
        visible: false
        clip: true
        layer.enabled: true

        Image {
            x: -card.x
            y: -card.y
            width: perfPanel.screen ? perfPanel.screen.width : 1920
            height: perfPanel.screen ? perfPanel.screen.height : 1080
            source: perfPanel.wallpaperSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Rectangle {
        id: panelBlurMask
        anchors.fill: card
        radius: 10
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: card
        source: panelBlurSourceBox
        visible: perfPanel.wallpaperSource.length > 0 && card.opacity > 0.01
        opacity: card.opacity
        scale: card.scale
        transformOrigin: Item.TopLeft
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: panelBlurMask
    }

    // Floating System Monitor List Panel (directly below PerformanceWidget)
    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((perfPanel.width - width - 8), perfPanel.anchorX))
        width: 245
        height: listCol.implicitHeight + 20
        radius: 10
        color: "#4d181825"
        border.color: "#33cdd6f4"
        border.width: 1

        opacity: perfPanel.isOpen ? 1.0 : 0.0
        scale: perfPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        HoverHandler {
            id: cardHover
        }

        ColumnLayout {
            id: listCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Text {
                Layout.leftMargin: 4
                text: "System Monitor"
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Repeater {
                model: perfPanel.metricsModel

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 6
                    color: rowMouse.containsMouse ? "#80313244" : "#4d1e1e2e"

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        VectorIcon {
                            Layout.alignment: Qt.AlignVCenter
                            name: rowItem.modelData.icon
                            color: rowItem.modelData.color
                            size: 14
                        }

                        Text {
                            Layout.fillWidth: true
                            text: rowItem.modelData.label
                            color: "#e2e8f0"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                        }

                        Text {
                            text: rowItem.modelData.value
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }
}
