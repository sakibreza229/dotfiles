import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../daemon/wallpaper"
import "../daemon/theme"

PanelWindow {
    id: picker

    property bool isOpen: false
    property int selectedIndex: 0
    property string searchQuery: ""
    readonly property var allWallpapers: WallpaperDaemon.wallpapers
    readonly property string currentWallpaper: WallpaperDaemon.currentWallpaper

    readonly property var wallpapers: {
        var q = searchQuery.trim().toLowerCase();
        if (q.length === 0) return allWallpapers;
        var out = [];
        for (var i = 0; i < allWallpapers.length; i++) {
            var p = allWallpapers[i];
            var name = p.split("/").pop().toLowerCase();
            if (name.indexOf(q) !== -1) out.push(p);
        }
        return out;
    }

    function fileBaseName(path) {
        if (!path) return "";
        var name = path.split("/").pop();
        var dot = name.lastIndexOf(".");
        return dot > 0 ? name.substring(0, dot) : name;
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

    function open() {
        searchQuery = "";
        searchInput.text = "";
        isOpen = true;
        WallpaperDaemon.refreshWallpapers();
        if (currentWallpaper.length > 0) {
            var idx = wallpapers.indexOf(currentWallpaper);
            if (idx !== -1) selectedIndex = idx;
        }
        focusTimer.restart();
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function nextWallpaper() {
        if (allWallpapers.length === 0 || WallpaperDaemon.onCooldown) return;
        var cur = allWallpapers.indexOf(currentWallpaper);
        var next = (cur + 1) % allWallpapers.length;
        WallpaperDaemon.applyWallpaper(allWallpapers[next]);
    }

    function selectAndApply(index) {
        if (wallpapers.length === 0 || WallpaperDaemon.onCooldown) return;
        var n = wallpapers.length;
        var wrapped = ((index % n) + n) % n;
        if (wrapped !== selectedIndex) {
            selectedIndex = wrapped;
        }
        WallpaperDaemon.applyWallpaper(wallpapers[wrapped]);
    }

    Timer {
        id: focusTimer
        interval: 40
        repeat: false
        onTriggered: {
            if (picker.isOpen) searchInput.forceActiveFocus();
        }
    }

    // Click outside card to close
    MouseArea {
        anchors.fill: parent
        enabled: picker.isOpen
        onClicked: picker.close()
    }

    // Centered Wallpaper Picker Card
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 1060
        height: 390
        radius: 16
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: picker.isOpen ? 1.0 : 0.0
        scale: picker.isOpen ? 1.0 : 0.95

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // ─── Top Search Bar ──────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    radius: 19
                    color: ThemeDaemon.bgPill
                    border.color: searchInput.activeFocus ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                    border.width: 1

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 14
                            rightMargin: 12
                        }
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                            color: ThemeDaemon.accent
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 12
                            clip: true
                            onTextChanged: {
                                picker.searchQuery = text;
                                picker.selectedIndex = 0;
                            }

                            Keys.onEscapePressed: picker.close()
                            Keys.onReturnPressed: {
                                if (picker.wallpapers.length > 0) {
                                    picker.selectAndApply(picker.selectedIndex);
                                    picker.close();
                                }
                            }
                            Keys.onLeftPressed: picker.selectAndApply(picker.selectedIndex - 1)
                            Keys.onRightPressed: picker.selectAndApply(picker.selectedIndex + 1)
                            Keys.onUpPressed: picker.selectAndApply(picker.selectedIndex - 1)
                            Keys.onDownPressed: picker.selectAndApply(picker.selectedIndex + 1)

                            Text {
                                visible: parent.text.length === 0
                                text: "Search wallpapers..."
                                color: ThemeDaemon.textMuted
                                font: parent.font
                            }
                        }

                        Text {
                            visible: searchInput.text.length > 0
                            text: "󰅖"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: ThemeDaemon.textMuted

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchInput.text = "";
                                    searchInput.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                // Transition Mode Pill
                Rectangle {
                    Layout.preferredHeight: 38
                    Layout.preferredWidth: transLabel.implicitWidth + 22
                    radius: 19
                    color: transMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: transLabel
                        anchors.centerIn: parent
                        text: "Anim: " + WallpaperDaemon.transitionMode
                        color: ThemeDaemon.accentSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: transMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperDaemon.cycleTransitionMode()
                    }
                }

                // Random Wallpaper Pill
                Rectangle {
                    Layout.preferredHeight: 38
                    Layout.preferredWidth: randLabel.implicitWidth + 22
                    radius: 19
                    color: randMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: randLabel
                        anchors.centerIn: parent
                        text: "󰒟 Random"
                        color: ThemeDaemon.accent
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: randMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (picker.wallpapers.length > 0) {
                                var idx = Math.floor(Math.random() * picker.wallpapers.length);
                                picker.selectAndApply(idx);
                            }
                        }
                    }
                }

                // Close Button
                Rectangle {
                    Layout.preferredHeight: 38
                    Layout.preferredWidth: 38
                    radius: 19
                    color: closeMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    border.color: ThemeDaemon.borderSoft
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        color: closeMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.close()
                    }
                }
            }

            // ─── Coverflow Horizontal Carousel ───────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Text {
                    visible: picker.wallpapers.length === 0
                    anchors.centerIn: parent
                    text: "No wallpapers match \"" + picker.searchQuery + "\""
                    color: ThemeDaemon.textMuted
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                }

                PathView {
                    id: slider
                    visible: picker.wallpapers.length > 0
                    anchors.fill: parent
                    model: picker.wallpapers
                    currentIndex: picker.selectedIndex
                    pathItemCount: Math.min(7, Math.max(1, picker.wallpapers.length))
                    preferredHighlightBegin: 0.5
                    preferredHighlightEnd: 0.5
                    highlightRangeMode: PathView.StrictlyEnforceRange
                    highlightMoveDuration: 260
                    interactive: true
                    dragMargin: width

                    onCurrentIndexChanged: {
                        if (picker.isOpen && currentIndex !== picker.selectedIndex && currentIndex >= 0 && currentIndex < picker.wallpapers.length) {
                            picker.selectAndApply(currentIndex);
                        }
                    }

                    path: Path {
                        startX: 70
                        startY: slider.height / 2
                        PathAttribute { name: "itemScale"; value: 0.42 }
                        PathAttribute { name: "itemOpacity"; value: 0.38 }
                        PathAttribute { name: "itemZ"; value: 1 }

                        PathLine { x: slider.width * 0.28; y: slider.height / 2 }
                        PathAttribute { name: "itemScale"; value: 0.72 }
                        PathAttribute { name: "itemOpacity"; value: 0.78 }
                        PathAttribute { name: "itemZ"; value: 3 }

                        PathLine { x: slider.width / 2; y: slider.height / 2 }
                        PathAttribute { name: "itemScale"; value: 1.0 }
                        PathAttribute { name: "itemOpacity"; value: 1.0 }
                        PathAttribute { name: "itemZ"; value: 6 }

                        PathLine { x: slider.width * 0.72; y: slider.height / 2 }
                        PathAttribute { name: "itemScale"; value: 0.72 }
                        PathAttribute { name: "itemOpacity"; value: 0.78 }
                        PathAttribute { name: "itemZ"; value: 3 }

                        PathLine { x: slider.width - 70; y: slider.height / 2 }
                        PathAttribute { name: "itemScale"; value: 0.42 }
                        PathAttribute { name: "itemOpacity"; value: 0.38 }
                        PathAttribute { name: "itemZ"; value: 1 }
                    }

                    delegate: Item {
                        id: slide
                        required property string modelData
                        required property int index

                        readonly property bool isSelected: index === picker.selectedIndex
                        readonly property bool isCurrent: modelData === picker.currentWallpaper

                        width: 400
                        height: slider.height - 16
                        scale: PathView.itemScale
                        opacity: PathView.itemOpacity
                        z: PathView.itemZ

                        Item {
                            anchors.fill: parent

                            Image {
                                id: thumbImg
                                anchors.fill: parent
                                source: "file://" + slide.modelData
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(480, 290)
                                visible: false
                            }

                            Rectangle {
                                id: thumbMask
                                anchors.fill: parent
                                radius: 14
                                visible: false
                                layer.enabled: true
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: thumbImg
                                maskEnabled: true
                                maskSource: thumbMask
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 14
                                color: "transparent"
                                border.width: slide.isSelected ? 2 : 1
                                border.color: slide.isSelected ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                            }

                            // Active Desktop Checkmark Badge (top-right)
                            Rectangle {
                                visible: slide.isCurrent
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 10
                                width: 24
                                height: 24
                                radius: 12
                                color: ThemeDaemon.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: "✓"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: ThemeDaemon.bgBase
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: picker.selectAndApply(slide.index)
                            }
                        }
                    }
                }

                WheelHandler {
                    onWheel: event => {
                        if (event.angleDelta.y > 0 || event.angleDelta.x > 0) {
                            picker.selectAndApply(picker.selectedIndex - 1);
                        } else if (event.angleDelta.y < 0 || event.angleDelta.x < 0) {
                            picker.selectAndApply(picker.selectedIndex + 1);
                        }
                    }
                }
            }

            // ─── Bottom Caption Row (filename • On the desktop • index/total) ─
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 10
                visible: picker.wallpapers.length > 0

                readonly property string selectedPath: (picker.selectedIndex >= 0 && picker.selectedIndex < picker.wallpapers.length)
                    ? picker.wallpapers[picker.selectedIndex]
                    : ""
                readonly property bool isOnDesktop: selectedPath === picker.currentWallpaper && selectedPath.length > 0

                Text {
                    text: picker.fileBaseName(parent.selectedPath)
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    visible: parent.isOnDesktop
                    width: desktopBadgeTxt.implicitWidth + 16
                    height: 22
                    radius: 11
                    color: ThemeDaemon.accent

                    Text {
                        id: desktopBadgeTxt
                        anchors.centerIn: parent
                        text: "On the desktop"
                        color: ThemeDaemon.bgBase
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    text: (picker.selectedIndex + 1) + " / " + picker.wallpapers.length
                    color: ThemeDaemon.textSecondary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                }
            }
        }
    }
}
