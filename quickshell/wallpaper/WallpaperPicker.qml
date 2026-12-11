import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import "../daemon/wallpaper"
import "../daemon/theme"

PanelWindow {
    id: picker

    property bool isOpen: false
    property bool dragging: false

    // true once thumbnails are allowed to load; they then stay in memory
    property bool warmed: false

    // cursor = integer step, viewPos = smoothly animated (or dragged) position
    property int cursor: 0
    property real viewPos: 0

    readonly property var allWallpapers: WallpaperDaemon.wallpapers
    readonly property string currentWallpaper: WallpaperDaemon.currentWallpaper
    readonly property var wallpapers: WallpaperDaemon.wallpapers

    readonly property int selectedIndex: wallpapers.length > 0
        ? (((cursor % wallpapers.length) + wallpapers.length) % wallpapers.length)
        : 0
    readonly property string selectedPath: wallpapers.length > 0 ? wallpapers[selectedIndex] : ""

    function fileBaseName(path) {
        if (!path) return "";
        var name = path.split("/").pop();
        var dot = name.lastIndexOf(".");
        return dot > 0 ? name.substring(0, dot) : name;
    }

    // Slow, soft glide
    Behavior on viewPos {
        enabled: !picker.dragging
        NumberAnimation { duration: 480; easing.type: Easing.OutQuart }
    }

    onCursorChanged: viewPos = cursor

    // Preload thumbnails shortly after shell start, so the first open is instant too
    Component.onCompleted: warmTimer.start()

    Timer {
        id: warmTimer
        interval: 1000
        repeat: false
        onTriggered: picker.warmed = true
    }

    // Circular offset of item `i` relative to position `s` (works with fractional s)
    function wrapOffset(i, s, n) {
        if (n <= 0) return 0;
        var d = (((i - s) % n) + n) % n;
        if (d > n / 2) d -= n;
        return d;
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
        isOpen = true;
        warmed = true;
        WallpaperDaemon.refreshWallpapers();
        if (currentWallpaper.length > 0) {
            var idx = wallpapers.indexOf(currentWallpaper);
            if (idx !== -1) {
                // jump without animation
                dragging = true;
                cursor = idx;
                viewPos = idx;
                dragging = false;
            }
        }
        keyScope.forceActiveFocus();
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function nextWallpaper() {
        if (allWallpapers.length === 0) return;
        var cur = allWallpapers.indexOf(currentWallpaper);
        var next = (cur + 1) % allWallpapers.length;
        WallpaperDaemon.applyWallpaper(allWallpapers[next]);
    }

    // Move by `delta` steps; wallpaper is applied after a short delay (debounced)
    function go(delta) {
        if (wallpapers.length === 0) return;
        cursor += delta;
        applyTimer.restart();
    }

    function selectAndApply(index) {
        if (wallpapers.length === 0) return;
        var d = Math.round(wrapOffset(index, cursor, wallpapers.length));
        if (d !== 0) go(d);
    }

    function confirm() {
        applyTimer.stop();
        if (wallpapers.length > 0 && selectedPath !== currentWallpaper)
            WallpaperDaemon.applyWallpaper(selectedPath);
        close();
    }

    Timer {
        id: applyTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (picker.wallpapers.length > 0 && picker.selectedPath !== picker.currentWallpaper)
                WallpaperDaemon.applyWallpaper(picker.selectedPath);
        }
    }

    // Click outside card to close
    MouseArea {
        anchors.fill: parent
        enabled: picker.isOpen
        onClicked: picker.close()
    }

    // Full-width Wallpaper Picker (no outer panel)
    Item {
        id: card
        anchors.centerIn: parent
        width: picker.width
        height: 560

        opacity: picker.isOpen ? 1.0 : 0.0
        scale: picker.isOpen ? 1.0 : 0.95

        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
        }

        FocusScope {
            id: keyScope
            anchors.fill: parent
            focus: picker.isOpen

            Keys.onEscapePressed: picker.close()
            Keys.onReturnPressed: picker.confirm()
            Keys.onUpPressed: picker.go(-1)
            Keys.onDownPressed: picker.go(1)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 16
            anchors.bottomMargin: 16
            anchors.leftMargin: 0
            anchors.rightMargin: 0
            spacing: 14

            // ─── Circular Thumbnail Row ──────────────────────────────────────
            Item {
                id: sliderArea
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Layout values
                readonly property real skew: 44
                readonly property real gap: 14
                readonly property real overlap: skew - gap

                readonly property real activeW: width * 0.38
                readonly property real itemW: width * 0.145
                readonly property real shrink: 0.77
                readonly property real minW: width * 0.065
                readonly property real heightStep: 22
                readonly property real minH: 90

                readonly property int range: Math.min(7, Math.floor(picker.wallpapers.length / 2))

                // ── integer-step layout functions ──
                function wAt(k) {
                    k = Math.abs(k);
                    if (k === 0) return activeW;
                    return Math.max(minW, itemW * Math.pow(shrink, k - 1));
                }

                function hAt(k) {
                    k = Math.abs(k);
                    return Math.max(minH, height - 16 - k * heightStep);
                }

                function oAt(k) {
                    k = Math.abs(k);
                    if (k === 0) return 1.0;
                    if (k > range) return 0.0;
                    return Math.max(0.35, 0.75 - (k - 1) * 0.12);
                }

                function leftEdge(d) {
                    var k = Math.abs(d);
                    if (k === 0) return (width - activeW) / 2;
                    var sum = 0;
                    for (var j = 1; j < k; j++) sum += wAt(j);
                    if (d > 0)
                        return width / 2 + activeW / 2 + sum - k * overlap;
                    return width / 2 - activeW / 2 - sum + k * overlap - wAt(k);
                }

                // ── fractional versions: interpolate between neighbouring steps ──
                function lerpFn(fn, v) {
                    var a = Math.floor(v);
                    var t = v - a;
                    return fn(a) * (1 - t) + fn(a + 1) * t;
                }

                function wF(v) { return lerpFn(wAt, v); }
                function hF(v) { return lerpFn(hAt, v); }
                function oF(v) { return lerpFn(oAt, v); }
                function xF(v) { return lerpFn(leftEdge, v); }

                Repeater {
                    model: picker.wallpapers

                    delegate: Item {
                        id: slide
                        required property string modelData
                        required property int index

                        // Everything is derived from picker.viewPos, so one animation moves all items
                        readonly property real offset: picker.wrapOffset(index, picker.viewPos, picker.wallpapers.length)
                        readonly property real dist: Math.abs(offset)
                        readonly property bool isSelected: dist < 0.5
                        readonly property bool shown: dist < sliderArea.range + 1
                        readonly property real skew: sliderArea.skew

                        visible: shown
                        z: 100 - dist

                        x: sliderArea.xF(offset)
                        width: sliderArea.wF(dist)
                        height: sliderArea.hF(dist)
                        y: (sliderArea.height - height) / 2
                        opacity: sliderArea.oF(dist)

                        Loader {
                            anchors.fill: parent
                            // stay loaded once warmed, so reopening the picker doesn't re-decode images
                            active: picker.warmed

                            sourceComponent: Item {
                                Image {
                                    id: thumbImg
                                    anchors.fill: parent
                                    source: "file://" + slide.modelData
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    sourceSize: Qt.size(640, 360)
                                    visible: false
                                }

                                // Parallelogram mask
                                Shape {
                                    id: thumbMask
                                    anchors.fill: parent
                                    visible: false
                                    layer.enabled: true
                                    layer.smooth: true

                                    ShapePath {
                                        fillColor: "white"
                                        strokeColor: "transparent"
                                        startX: slide.skew
                                        startY: 0
                                        PathLine { x: thumbMask.width; y: 0 }
                                        PathLine { x: thumbMask.width - slide.skew; y: thumbMask.height }
                                        PathLine { x: 0; y: thumbMask.height }
                                        PathLine { x: slide.skew; y: 0 }
                                    }
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: thumbImg
                                    maskEnabled: true
                                    maskSource: thumbMask
                                }

                                // Parallelogram border
                                Shape {
                                    id: thumbBorder
                                    anchors.fill: parent

                                    ShapePath {
                                        fillColor: "transparent"
                                        strokeColor: slide.isSelected ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                                        strokeWidth: slide.isSelected ? 2 : 1
                                        joinStyle: ShapePath.RoundJoin
                                        startX: slide.skew
                                        startY: 0

                                        PathLine { x: thumbBorder.width; y: 0 }
                                        PathLine { x: thumbBorder.width - slide.skew; y: thumbBorder.height }
                                        PathLine { x: 0; y: thumbBorder.height }
                                        PathLine { x: slide.skew; y: 0 }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: picker.selectAndApply(slide.index)
                                }
                            }
                        }
                    }
                }

                // Mouse / touch drag: items follow the pointer, snap to nearest on release
                DragHandler {
                    id: drag
                    target: null
                    xAxis.enabled: true
                    yAxis.enabled: false

                    property real startPos: 0
                    readonly property real pxPerItem: Math.max(1, sliderArea.itemW * 0.85)

                    onActiveChanged: {
                        if (active) {
                            applyTimer.stop();
                            startPos = picker.viewPos;
                            picker.dragging = true;
                        } else {
                            var t = Math.round(picker.viewPos);
                            picker.dragging = false;
                            picker.cursor = t;
                            picker.viewPos = t;   // animates smoothly to the snapped position
                            applyTimer.restart();
                        }
                    }

                    onTranslationChanged: {
                        if (active)
                            picker.viewPos = startPos - translation.x / pxPerItem;
                    }
                }
            }

            // ─── Bottom Caption Row (filename • On the desktop • index/total) ─
            RowLayout {
                id: captionRow
                Layout.alignment: Qt.AlignHCenter
                spacing: 10
                visible: picker.wallpapers.length > 0

                readonly property bool isOnDesktop: picker.selectedPath === picker.currentWallpaper && picker.selectedPath.length > 0

                Item {
                    implicitWidth: nameTxt.implicitWidth
                    implicitHeight: nameTxt.implicitHeight

                    Text {
                        x: 1
                        y: 2
                        text: nameTxt.text
                        color: "#B3000000"
                        font: nameTxt.font
                    }

                    Text {
                        id: nameTxt
                        text: picker.fileBaseName(picker.selectedPath)
                        color: "#F4F4F8"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                Rectangle {
                    visible: captionRow.isOnDesktop
                    implicitWidth: desktopBadgeTxt.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: ThemeDaemon.accent

                    Text {
                        id: desktopBadgeTxt
                        anchors.centerIn: parent
                        text: "On the desktop"
                        color: ThemeDaemon.textOnAccent
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }

                Item {
                    implicitWidth: countTxt.implicitWidth
                    implicitHeight: countTxt.implicitHeight

                    Text {
                        x: 1
                        y: 2
                        text: countTxt.text
                        color: "#B3000000"
                        font: countTxt.font
                    }

                    Text {
                        id: countTxt
                        text: (picker.selectedIndex + 1) + " / " + picker.wallpapers.length
                        color: "#eeeeee"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}