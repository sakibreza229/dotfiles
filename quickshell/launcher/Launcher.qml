import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../statusbar/widgets"
import "../daemon/theme"

PanelWindow {
    id: launcher

    signal commandTriggered(string commandId)

    property string searchQuery: ""
    property int selectedIndex: 0
    property bool isOpen: false

    readonly property bool isCommandMode: searchQuery.trim().indexOf(">") === 0

    readonly property var mockCommands: [
        { id: "wallpaper",  title: "Change Wallpaper",        category: "Appearance", description: "Browse and set desktop wallpaper",                icon: "sun" },
        { id: "theme",      title: "Change Color Theme",      category: "Appearance", description: "Pick color palette or dynamic wallpaper theme",   icon: "moon" },
        { id: "darkmode",   title: "Toggle Dark / Light Mode",category: "Appearance", description: "Switch between dark and light color scheme",      icon: "sun" },
        { id: "nightlight", title: "Toggle Night Light",      category: "Display",    description: "Enable or disable hyprsunset blue light filter",  icon: "moon" },
        { id: "clipboard",  title: "Clipboard Manager",       category: "Tools",      description: "Browse and paste clipboard history",              icon: "clipboard" },
        { id: "screenshot", title: "Screenshot Region",       category: "Tools",      description: "Capture a screen region to clipboard & Pictures", icon: "screenshot" },
        { id: "wifi",       title: "Toggle Wi-Fi",            category: "Network",    description: "Enable or disable wireless networking",           icon: "wifi" },
        { id: "bluetooth",  title: "Toggle Bluetooth",        category: "Network",    description: "Power on or off Bluetooth adapter",               icon: "bluetooth" },
        { id: "mute",       title: "Toggle Audio Mute",       category: "System",     description: "Mute or unmute default audio output",             icon: "volume" },
        { id: "reload",     title: "Reload Quickshell",       category: "System",     description: "Restart Quickshell daemon",                       icon: "restart" }
    ]

    visible: isOpen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: true
    exclusiveZone: 0

    function open() {
        searchQuery = "";
        searchInput.text = "";
        selectedIndex = 0;
        isOpen = true;
        searchInput.forceActiveFocus();
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function activateItem(item) {
        if (!item) return;
        if (isCommandMode) {
            close();
            commandTriggered(item.id || "");
        } else {
            item.execute();
            close();
        }
    }

    readonly property var filteredItems: {
        var q = searchQuery.trim();
        if (isCommandMode) {
            var cmdQ = q.substring(1).trim().toLowerCase();
            var cmds = [];
            for (var c = 0; c < mockCommands.length; c++) {
                var cmd = mockCommands[c];
                if (cmdQ.length === 0
                    || cmd.title.toLowerCase().indexOf(cmdQ) !== -1
                    || cmd.category.toLowerCase().indexOf(cmdQ) !== -1
                    || cmd.description.toLowerCase().indexOf(cmdQ) !== -1) {
                    cmds.push(cmd);
                }
            }
            return cmds;
        }

        if (typeof DesktopEntries === "undefined" || !DesktopEntries.applications) return [];
        var all = DesktopEntries.applications.values;
        var appQ = q.toLowerCase();
        var result = [];

        for (var i = 0; i < all.length; i++) {
            var app = all[i];
            if (!app || app.noDisplay) continue;
            var name = (app.name || "").toLowerCase();
            var generic = (app.genericName || "").toLowerCase();
            var comment = (app.comment || "").toLowerCase();

            if (appQ.length === 0 || name.indexOf(appQ) !== -1 || generic.indexOf(appQ) !== -1 || comment.indexOf(appQ) !== -1) {
                result.push(app);
            }
        }

        result.sort(function(a, b) {
            var na = (a.name || "").toLowerCase();
            var nb = (b.name || "").toLowerCase();
            if (appQ.length > 0) {
                var aStarts = na.indexOf(appQ) === 0;
                var bStarts = nb.indexOf(appQ) === 0;
                if (aStarts && !bStarts) return -1;
                if (!aStarts && bStarts) return 1;
            }
            return na.localeCompare(nb);
        });

        return result;
    }

    onFilteredItemsChanged: {
        if (selectedIndex >= filteredItems.length) {
            selectedIndex = Math.max(0, filteredItems.length - 1);
        }
    }

    // Click outside card to close
    MouseArea {
        anchors.fill: parent
        onClicked: launcher.close()
    }

    // Centered Launcher Card (matches statusbar Catppuccin theme)
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 520
        height: 460
        radius: 12
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.borderOuter
        border.width: 1

        // Prevent clicks inside card from closing
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Search Input Pill
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                radius: 8
                color: Colors.withAlpha("b3", Colors.rawSurface)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    // Vector Search Icon
                    Canvas {
                        Layout.preferredWidth: 15
                        Layout.preferredHeight: 15
                        antialiasing: true
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            ctx.strokeStyle = ThemeDaemon.accent;
                            ctx.lineWidth = 1.6;
                            ctx.lineCap = "round";
                            ctx.beginPath();
                            ctx.arc(6.5, 6.5, 4.5, 0, Math.PI * 2);
                            ctx.stroke();
                            ctx.beginPath();
                            ctx.moveTo(10.0, 10.0);
                            ctx.lineTo(13.5, 13.5);
                            ctx.stroke();
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Search apps or type > for settings..."
                            color: ThemeDaemon.textMuted
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                            visible: searchInput.text.length === 0
                        }

                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: ThemeDaemon.textBody
                            selectionColor: ThemeDaemon.accent
                            selectedTextColor: "#11111b"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 13
                            focus: true

                            onTextChanged: {
                                launcher.searchQuery = text;
                                launcher.selectedIndex = 0;
                                appList.positionViewAtBeginning();
                            }

                            Keys.onEscapePressed: launcher.close()
                            Keys.onUpPressed: {
                                if (launcher.filteredItems.length > 0) {
                                    launcher.selectedIndex = Math.max(0, launcher.selectedIndex - 1);
                                    appList.positionViewAtIndex(launcher.selectedIndex, ListView.Contain);
                                }
                            }
                            Keys.onDownPressed: {
                                if (launcher.filteredItems.length > 0) {
                                    launcher.selectedIndex = Math.min(launcher.filteredItems.length - 1, launcher.selectedIndex + 1);
                                    appList.positionViewAtIndex(launcher.selectedIndex, ListView.Contain);
                                }
                            }
                            Keys.onReturnPressed: {
                                if (launcher.filteredItems.length > 0) {
                                    launcher.activateItem(launcher.filteredItems[launcher.selectedIndex]);
                                }
                            }
                            Keys.onEnterPressed: {
                                if (launcher.filteredItems.length > 0) {
                                    launcher.activateItem(launcher.filteredItems[launcher.selectedIndex]);
                                }
                            }
                        }
                    }

                    Text {
                        visible: launcher.filteredItems.length > 0
                        text: launcher.filteredItems.length + (launcher.isCommandMode ? " settings" : " apps")
                        color: launcher.isCommandMode ? ThemeDaemon.accentSecondary : ThemeDaemon.textMuted
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                    }
                }
            }

            // Results List (Apps or > Commands)
            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: launcher.filteredItems

                ScrollBar.vertical: ScrollBar {
                    id: vScrollBar
                    width: 6
                    policy: appList.contentHeight > appList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: vScrollBar.pressed ? ThemeDaemon.accent : (vScrollBar.hovered ? "#7f849c" : "#585b70")
                    }
                    background: Item {}
                }

                delegate: Rectangle {
                    id: appItem
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === launcher.selectedIndex

                    width: appList.width - (appList.contentHeight > appList.height ? 8 : 0)
                    height: 46
                    radius: 8
                    color: isSelected
                        ? Colors.withAlpha("cc", Colors.rawSurfaceHigh)
                        : (itemMouse.containsMouse ? Colors.withAlpha("99", Colors.rawSurfaceHigh) : Colors.withAlpha("b3", Colors.rawSurface))

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        // App icon (in app mode)
                        Item {
                            id: appIconBox
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            visible: !launcher.isCommandMode && appIcon.source.toString().length > 0

                            IconImage {
                                id: appIcon
                                anchors.fill: parent
                                width: 24
                                height: 24
                                source: {
                                    if (launcher.isCommandMode) return "";
                                    var ic = appItem.modelData.icon || "";
                                    if (ic.length === 0) return "";
                                    if (ic.startsWith("/") || ic.startsWith("file://") || ic.startsWith("image://")) return ic;
                                    var p = Quickshell.iconPath(ic);
                                    if (p && p.length > 0) return p;
                                    return Quickshell.iconPath(ic.toLowerCase(), true);
                                }
                            }
                        }

                        // Command icon (in > mode)
                        Rectangle {
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            radius: 6
                            color: "#40cba6f7"
                            visible: launcher.isCommandMode

                            VectorIcon {
                                anchors.centerIn: parent
                                name: launcher.isCommandMode ? (appItem.modelData.icon || "cpu") : "cpu"
                                color: ThemeDaemon.accentSecondary
                                size: 14
                            }
                        }

                        // Fallback letter badge only when app has no icon
                        Rectangle {
                            Layout.preferredWidth: 24
                            Layout.preferredHeight: 24
                            radius: 6
                            color: ThemeDaemon.bgTrack
                            visible: !launcher.isCommandMode && !appIconBox.visible

                            Text {
                                anchors.centerIn: parent
                                text: (appItem.modelData.name || "?").charAt(0).toUpperCase()
                                color: ThemeDaemon.accent
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: launcher.isCommandMode ? (appItem.modelData.title || "") : (appItem.modelData.name || "Unknown")
                                color: appItem.isSelected ? (launcher.isCommandMode ? ThemeDaemon.accentSecondary : ThemeDaemon.accent) : ThemeDaemon.textBody
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: launcher.isCommandMode
                                    ? (appItem.modelData.description || "")
                                    : (appItem.modelData.genericName || appItem.modelData.comment || "")
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }

                        // Category pill in command mode
                        Rectangle {
                            visible: launcher.isCommandMode && (appItem.modelData.category || "").length > 0
                            Layout.preferredHeight: 20
                            Layout.preferredWidth: catText.implicitWidth + 12
                            radius: 5
                            color: ThemeDaemon.bgTrack

                            Text {
                                id: catText
                                anchors.centerIn: parent
                                text: launcher.isCommandMode ? (appItem.modelData.category || "") : ""
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 10
                            }
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: launcher.selectedIndex = appItem.index
                        onClicked: launcher.activateItem(appItem.modelData)
                    }
                }

                // Empty state
                Text {
                    anchors.centerIn: parent
                    visible: launcher.filteredItems.length === 0
                    text: launcher.isCommandMode ? "No matching settings" : "No matching applications"
                    color: ThemeDaemon.textMuted
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                }
            }
        }
    }
}
