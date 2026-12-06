import QtQuick
import QtQuick.Layouts
import Quickshell
import "../daemon/theme"
import "../statusbar/widgets"

PanelWindow {
    id: archMenu

    property bool isOpen: false
    signal launcherRequested()

    readonly property var items: [
        { id: "launcher",  label: "Open Launcher",  icon: "grid-plus", color: ThemeDaemon.accent },
        { id: "terminal",  label: "Open Terminal",  icon: "terminal",  color: ThemeDaemon.accentGreen },
        { id: "wallpaper", label: "Wallpapers",     icon: "sun",       color: ThemeDaemon.accentYellow },
        { id: "theme",     label: "Color Theme",    icon: "moon",      color: ThemeDaemon.accentSecondary },
        { id: "settings",  label: "Settings",       icon: "balance",   color: ThemeDaemon.accentTertiary },
        { id: "about",     label: "About System",   icon: "cpu",       color: ThemeDaemon.accentPeach }
    ]

    function open()   { isOpen = true;  }
    function close()  { isOpen = false; }
    function toggle() { isOpen ? close() : open(); }

    function trigger(itemId) {
        close();
        if (itemId === "launcher") {
            launcherRequested();
        } else if (itemId === "terminal") {
            Quickshell.execDetached(["kitty"]);
        } else if (itemId === "wallpaper") {
            Quickshell.execDetached(["quickshell", "ipc", "call", "wallpaper", "open"]);
        } else if (itemId === "theme") {
            Quickshell.execDetached(["quickshell", "ipc", "call", "theme", "open"]);
        } else if (itemId === "settings") {
            Quickshell.execDetached(["quickshell", "ipc", "call", "settings", "open"]);
        } else if (itemId === "about") {
            Quickshell.execDetached(["kitty", "--hold", "fastfetch"]);
        }
    }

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

    MouseArea {
        anchors.fill: parent
        enabled: archMenu.isOpen
        onClicked: archMenu.close()
    }

    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 6
        anchors.leftMargin: 8
        width: 210
        height: listCol.implicitHeight + 20
        radius: 10
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        focus: archMenu.isOpen
        Keys.onEscapePressed: archMenu.close()

        opacity: archMenu.isOpen ? 1.0 : 0.0
        scale: archMenu.isOpen ? 1.0 : 0.96
        transformOrigin: Item.TopLeft

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: listCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 5

            Text {
                Layout.leftMargin: 4
                Layout.bottomMargin: 2
                text: "Arch Linux"
                color: ThemeDaemon.textPrimary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Repeater {
                model: archMenu.items

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 6
                    color: rowMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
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
                            color: rowMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textBody
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: archMenu.trigger(rowItem.modelData.id)
                    }
                }
            }
        }
    }
}
