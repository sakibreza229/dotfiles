import QtQuick
import QtQuick.Layouts
import Quickshell
import "../daemon/wallpaper"
import "../daemon/theme"

PanelWindow {
    id: picker

    property bool isOpen: false
    property int selectedIndex: 0
    readonly property var wallpapers: WallpaperDaemon.wallpapers
    readonly property string currentWallpaper: WallpaperDaemon.currentWallpaper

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
        WallpaperDaemon.refreshWallpapers();
        if (currentWallpaper.length > 0) {
            var idx = wallpapers.indexOf(currentWallpaper);
            if (idx !== -1) selectedIndex = idx;
        }
        keyHandler.forceActiveFocus();
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function nextWallpaper() {
        if (wallpapers.length === 0) return;
        selectedIndex = (selectedIndex + 1) % wallpapers.length;
        WallpaperDaemon.applyWallpaper(wallpapers[selectedIndex]);
    }

    function selectAndApply(index) {
        if (wallpapers.length === 0) return;
        var n = wallpapers.length;
        var wrapped = ((index % n) + n) % n;
        if (wrapped !== selectedIndex) {
            selectedIndex = wrapped;
        }
        WallpaperDaemon.applyWallpaper(wallpapers[wrapped]);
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
        width: 1040
        height: 340
        radius: 12
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: picker.isOpen ? 1.0 : 0.0
        scale: picker.isOpen ? 1.0 : 0.95

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Prevent clicks inside card from closing
        MouseArea {
            anchors.fill: parent
        }

        // Keyboard navigation handler (arrow keys immediately switch wallpaper)
        Item {
            id: keyHandler
            focus: picker.isOpen
            Keys.onEscapePressed: picker.close()
            Keys.onReturnPressed: picker.close()
            Keys.onEnterPressed: picker.close()
            Keys.onLeftPressed: picker.selectAndApply(picker.selectedIndex - 1)
            Keys.onRightPressed: picker.selectAndApply(picker.selectedIndex + 1)
            Keys.onUpPressed: picker.selectAndApply(picker.selectedIndex - 1)
            Keys.onDownPressed: picker.selectAndApply(picker.selectedIndex + 1)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // Header Bar
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Wallpapers"
                    color: ThemeDaemon.textBody
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 14
                    font.bold: true
                }

                Rectangle {
                    Layout.preferredHeight: 20
                    Layout.preferredWidth: countLabel.implicitWidth + 12
                    radius: 5
                    color: "#b31e1e2e"

                    Text {
                        id: countLabel
                        anchors.centerIn: parent
                        text: picker.wallpapers.length + " found"
                        color: ThemeDaemon.accent
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                    }
                }

                Item { Layout.fillWidth: true }

                // Transition Style Selector Pill
                Rectangle {
                    Layout.preferredHeight: 26
                    Layout.preferredWidth: transLabel.implicitWidth + 16
                    radius: 6
                    color: transMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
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

                // Random Wallpaper Button
                Rectangle {
                    Layout.preferredHeight: 26
                    Layout.preferredWidth: randLabel.implicitWidth + 16
                    radius: 6
                    color: randMouse.containsMouse ? "#cc313244" : "#b31e1e2e"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: randLabel
                        anchors.centerIn: parent
                        text: "Random"
                        color: ThemeDaemon.accentSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    MouseArea {
                        id: randMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (picker.wallpapers.length > 0) {
                                var idx = Math.floor(Math.random() * picker.wallpapers.length);
                                picker.selectedIndex = idx;
                                picker.applyWallpaper(picker.wallpapers[idx]);
                            }
                        }
                    }
                }

                // Close Button
                Rectangle {
                    Layout.preferredHeight: 26
                    Layout.preferredWidth: 26
                    radius: 6
                    color: closeMouse.containsMouse ? "#cc313244" : "#b31e1e2e"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: closeMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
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

            // Big Looping Horizontal Wallpaper Slider
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                PathView {
                    id: slider
                    anchors.fill: parent
                    model: picker.wallpapers
                    currentIndex: picker.selectedIndex
                    pathItemCount: 5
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
                        startX: 170
                        startY: slider.height / 2
                        PathAttribute { name: "itemScale"; value: 0.80 }
                        PathAttribute { name: "itemOpacity"; value: 0.65 }
                        PathAttribute { name: "itemZ"; value: 1 }

                        PathLine { x: slider.width / 2; y: slider.height / 2 }
                        PathAttribute { name: "itemScale"; value: 1.0 }
                        PathAttribute { name: "itemOpacity"; value: 1.0 }
                        PathAttribute { name: "itemZ"; value: 5 }

                        PathLine { x: slider.width - 170; y: slider.height / 2 }
                        PathAttribute { name: "itemScale"; value: 0.80 }
                        PathAttribute { name: "itemOpacity"; value: 0.65 }
                        PathAttribute { name: "itemZ"; value: 1 }
                    }

                    delegate: Item {
                        id: slide
                        required property string modelData
                        required property int index

                        readonly property bool isSelected: index === picker.selectedIndex
                        readonly property bool isCurrent: modelData === picker.currentWallpaper

                        width: 360
                        height: slider.height - 12
                        scale: PathView.itemScale
                        opacity: PathView.itemOpacity
                        z: PathView.itemZ

                        Rectangle {
                            anchors.fill: parent
                            radius: 10
                            color: "#b31e1e2e"
                            clip: true

                            Image {
                                anchors.fill: parent
                                anchors.margins: slide.isSelected ? 2 : 0
                                source: "file://" + slide.modelData
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(440, 260)
                            }

                            // Active/Selected outline ring
                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: "transparent"
                                border.width: slide.isSelected ? 2 : (slide.isCurrent ? 1.5 : 0)
                                border.color: slide.isSelected ? ThemeDaemon.accent : ThemeDaemon.accentGreen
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

                // Mouse wheel loops through wallpapers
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
        }
    }
}
