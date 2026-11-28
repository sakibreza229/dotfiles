import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell

PanelWindow {
    id: powerProfilePanel

    property bool isOpen: false
    property var screenRef: null
    property string wallpaperSource: ""
    property real anchorX: 12
    property string activeProfile: "balanced"

    signal profileSelected(string profileId)

    readonly property var profiles: [
        { id: "performance", name: "Performance", icon: "flame",   color: "#f38ba8" },
        { id: "balanced",    name: "Balanced",    icon: "balance", color: "#89b4fa" },
        { id: "power-saver", name: "Power Saver", icon: "leaf",    color: "#a6e3a1" }
    ]

    screen: screenRef
    visible: isOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0

    function open() {
        isOpen = true;
        keyHandler.forceActiveFocus();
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
        enabled: powerProfilePanel.isOpen
        onClicked: powerProfilePanel.close()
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
            width: powerProfilePanel.screen ? powerProfilePanel.screen.width : 1920
            height: powerProfilePanel.screen ? powerProfilePanel.screen.height : 1080
            source: powerProfilePanel.wallpaperSource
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
        visible: powerProfilePanel.wallpaperSource.length > 0 && card.opacity > 0.01
        opacity: card.opacity
        scale: card.scale
        transformOrigin: Item.TopRight
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: panelBlurMask
    }

    // Floating Power Profile List Panel (below battery indicator)
    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: Math.max(8, Math.min((powerProfilePanel.width - width - 8), powerProfilePanel.anchorX - width))
        width: 210
        height: listCol.implicitHeight + 20
        radius: 10
        color: "#4d181825"
        border.color: "#33cdd6f4"
        border.width: 1

        opacity: powerProfilePanel.isOpen ? 1.0 : 0.0
        scale: powerProfilePanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopRight

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        Item {
            id: keyHandler
            focus: powerProfilePanel.isOpen
            Keys.onEscapePressed: powerProfilePanel.close()
        }

        ColumnLayout {
            id: listCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Text {
                Layout.leftMargin: 4
                text: "Power Profile"
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Repeater {
                model: powerProfilePanel.profiles

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    readonly property bool isActive: powerProfilePanel.activeProfile === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 6
                    color: rowItem.isActive
                        ? "#80313244"
                        : (rowMouse.containsMouse ? "#66313244" : "#4d1e1e2e")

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
                            text: rowItem.modelData.name
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        Rectangle {
                            visible: rowItem.isActive
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: rowItem.modelData.color
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            powerProfilePanel.profileSelected(rowItem.modelData.id);
                            powerProfilePanel.close();
                        }
                    }
                }
            }
        }
    }
}
