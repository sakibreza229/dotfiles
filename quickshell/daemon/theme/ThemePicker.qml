import QtQuick
import QtQuick.Layouts
import Quickshell

PanelWindow {
    id: themePicker

    property bool isOpen: false
    property int selectedIndex: 0
    readonly property var presets: ThemeDaemon.presets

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
        for (var i = 0; i < presets.length; i++) {
            if (presets[i].id === ThemeDaemon.activePreset) {
                selectedIndex = i;
                break;
            }
        }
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

    function selectAndApply(index) {
        if (presets.length === 0) return;
        var n = presets.length;
        var wrapped = ((index % n) + n) % n;
        selectedIndex = wrapped;
        ThemeDaemon.applyPreset(presets[wrapped].id);
    }

    // Click outside card to close
    MouseArea {
        anchors.fill: parent
        enabled: themePicker.isOpen
        onClicked: themePicker.close()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 760
        height: contentCol.implicitHeight + 36
        radius: 12
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.borderOuter
        border.width: 1

        opacity: themePicker.isOpen ? 1.0 : 0.0
        scale: themePicker.isOpen ? 1.0 : 0.95

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        Item {
            id: keyHandler
            focus: themePicker.isOpen

            Keys.onEscapePressed: themePicker.close()
            Keys.onLeftPressed: themePicker.selectAndApply(themePicker.selectedIndex - 1)
            Keys.onRightPressed: themePicker.selectAndApply(themePicker.selectedIndex + 1)
            Keys.onUpPressed: themePicker.selectAndApply(themePicker.selectedIndex - 4)
            Keys.onDownPressed: themePicker.selectAndApply(themePicker.selectedIndex + 4)
            Keys.onReturnPressed: themePicker.close()
            Keys.onEnterPressed: themePicker.close()
        }

        ColumnLayout {
            id: contentCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 18
            }
            spacing: 14

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Color Theme"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }

                Rectangle {
                    Layout.preferredHeight: 20
                    Layout.preferredWidth: activeLbl.implicitWidth + 14
                    radius: 6
                    color: ThemeDaemon.bgPill

                    Text {
                        id: activeLbl
                        anchors.centerIn: parent
                        text: {
                            for (var i = 0; i < themePicker.presets.length; i++) {
                                if (themePicker.presets[i].id === ThemeDaemon.activePreset) {
                                    return themePicker.presets[i].name;
                                }
                            }
                            return ThemeDaemon.activePreset;
                        }
                        color: ThemeDaemon.accent
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "Arrows to preview • Enter / Esc to close"
                    color: ThemeDaemon.textSecondary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                }
            }

            // Theme Grid (4 columns x 2 rows)
            GridLayout {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 10
                rowSpacing: 10

                Repeater {
                    model: themePicker.presets

                    delegate: Rectangle {
                        id: themeTile
                        required property var modelData
                        required property int index

                        readonly property bool isActive: ThemeDaemon.activePreset === modelData.id
                        readonly property bool isSelected: index === themePicker.selectedIndex

                        Layout.fillWidth: true
                        Layout.preferredHeight: 92
                        radius: 10
                        color: (isActive || isSelected || tileMouse.containsMouse)
                            ? ThemeDaemon.bgHover
                            : ThemeDaemon.bgPill
                        border.color: isActive
                            ? modelData.primary
                            : (isSelected ? ThemeDaemon.border : "transparent")
                        border.width: isActive ? 2 : 1

                        Behavior on color { ColorAnimation { duration: 120 } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            // Mini preview bar
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 26
                                radius: 6
                                color: themeTile.modelData.bg

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Repeater {
                                        model: [
                                            themeTile.modelData.primary,
                                            themeTile.modelData.secondary,
                                            themeTile.modelData.tertiary,
                                            themeTile.modelData.warning,
                                            themeTile.modelData.error
                                        ]

                                        delegate: Rectangle {
                                            required property string modelData
                                            width: 12
                                            height: 12
                                            radius: 6
                                            color: modelData
                                        }
                                    }
                                }
                            }

                            // Theme Name
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Rectangle {
                                    visible: themeTile.isActive
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: themeTile.modelData.primary
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: themeTile.modelData.name
                                    color: themeTile.isActive ? ThemeDaemon.textPrimary : ThemeDaemon.textBody
                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                    font.pixelSize: 11
                                    font.weight: themeTile.isActive ? Font.Medium : Font.Normal
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: themePicker.selectAndApply(themeTile.index)
                        }
                    }
                }
            }
        }
    }
}
