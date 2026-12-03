import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../daemon/theme"
import "../tools"

PanelWindow {
    id: overlayRoot

    visible: ScreenshotTool.overlayOpen
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.namespace: "quickshell-screenshot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: ScreenshotTool.overlayOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string mode: "region" // "region" | "window" | "screen" | "color"
    property real selX: 0
    property real selY: 0
    property real selW: 0
    property real selH: 0

    // Interaction state: "none" | "draw" | "move" | "tl" | "t" | "tr" | "r" | "br" | "b" | "bl" | "l"
    property string dragKind: "none"
    property real startMouseX: 0
    property real startMouseY: 0
    property real origX: 0
    property real origY: 0
    property real origW: 0
    property real origH: 0

    readonly property bool hasSelection: selW >= 4 && selH >= 4

    onVisibleChanged: {
        if (visible) {
            mode = "region";
            dragKind = "none";
            if (width > 0 && height > 0) {
                resetSelection();
            }
            keyScope.forceActiveFocus();
        } else {
            selW = 0;
            selH = 0;
        }
    }

    onWidthChanged: {
        if (visible && width > 0 && height > 0 && !hasSelection) {
            resetSelection();
        }
    }

    onHeightChanged: {
        if (visible && width > 0 && height > 0 && !hasSelection) {
            resetSelection();
        }
    }

    function setMode(m) {
        mode = m;
        if (m === "screen") {
            selX = 0;
            selY = 0;
            selW = width;
            selH = height;
        } else if (m === "region" && !hasSelection) {
            selW = Math.round(width * 0.45);
            selH = Math.round(height * 0.45);
            selX = Math.round((width - selW) / 2);
            selY = Math.round((height - selH) / 2);
        }
    }

    function resetSelection() {
        if (mode === "screen") {
            setMode("screen");
        } else {
            selW = Math.round(width * 0.45);
            selH = Math.round(height * 0.45);
            selX = Math.round((width - selW) / 2);
            selY = Math.round((height - selH) / 2);
        }
    }

    function clampSelection() {
        selW = Math.max(8, Math.min(width, selW));
        selH = Math.max(8, Math.min(height, selH));
        selX = Math.max(0, Math.min(width - selW, selX));
        selY = Math.max(0, Math.min(height - selH, selY));
    }

    function hitHandle(mx, my) {
        if (!hasSelection || mode !== "region") return "none";
        var pad = 10;
        var x1 = selX, x2 = selX + selW, xm = selX + selW / 2;
        var y1 = selY, y2 = selY + selH, ym = selY + selH / 2;
        if (Math.abs(mx - x1) <= pad && Math.abs(my - y1) <= pad) return "tl";
        if (Math.abs(mx - x2) <= pad && Math.abs(my - y1) <= pad) return "tr";
        if (Math.abs(mx - x2) <= pad && Math.abs(my - y2) <= pad) return "br";
        if (Math.abs(mx - x1) <= pad && Math.abs(my - y2) <= pad) return "bl";
        if (Math.abs(mx - xm) <= pad && Math.abs(my - y1) <= pad) return "t";
        if (Math.abs(mx - xm) <= pad && Math.abs(my - y2) <= pad) return "b";
        if (Math.abs(mx - x1) <= pad && Math.abs(my - ym) <= pad) return "l";
        if (Math.abs(mx - x2) <= pad && Math.abs(my - ym) <= pad) return "r";
        if (mx >= x1 && mx <= x2 && my >= y1 && my <= y2) return "move";
        return "draw";
    }

    function cursorForHit(kind) {
        if (mode === "color") return Qt.CrossCursor;
        if (mode === "window") return Qt.PointingHandCursor;
        if (kind === "tl" || kind === "br") return Qt.SizeFDiagCursor;
        if (kind === "tr" || kind === "bl") return Qt.SizeBDiagCursor;
        if (kind === "t" || kind === "b") return Qt.SizeVerCursor;
        if (kind === "l" || kind === "r") return Qt.SizeHorCursor;
        if (kind === "move") return Qt.SizeAllCursor;
        return Qt.CrossCursor;
    }

    function snapWindowAt(mx, my) {
        var rects = ScreenshotTool.windowRects || [];
        for (var i = 0; i < rects.length; i++) {
            var r = rects[i];
            if (mx >= r.x && mx <= r.x + r.w && my >= r.y && my <= r.y + r.h) {
                selX = Math.max(0, r.x);
                selY = Math.max(0, r.y);
                selW = Math.min(width - selX, r.w);
                selH = Math.min(height - selY, r.h);
                return;
            }
        }
    }

    FocusScope {
        id: keyScope
        anchors.fill: parent
        focus: ScreenshotTool.overlayOpen

        Keys.onPressed: event => {
            var step = (event.modifiers & Qt.ShiftModifier) ? 10 : 1;
            var ctrl = (event.modifiers & Qt.ControlModifier);

            if (event.key === Qt.Key_Escape) {
                ScreenshotTool.closeOverlay();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (overlayRoot.hasSelection) {
                    ScreenshotTool.executeAction("capture", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_E) {
                if (overlayRoot.hasSelection) {
                    ScreenshotTool.executeAction("edit", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_T) {
                if (overlayRoot.hasSelection) {
                    ScreenshotTool.executeAction("text", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Left) {
                if (ctrl) overlayRoot.selW -= step;
                else overlayRoot.selX -= step;
                overlayRoot.clampSelection();
                event.accepted = true;
            } else if (event.key === Qt.Key_Right) {
                if (ctrl) overlayRoot.selW += step;
                else overlayRoot.selX += step;
                overlayRoot.clampSelection();
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                if (ctrl) overlayRoot.selH -= step;
                else overlayRoot.selY -= step;
                overlayRoot.clampSelection();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                if (ctrl) overlayRoot.selH += step;
                else overlayRoot.selY += step;
                overlayRoot.clampSelection();
                event.accepted = true;
            }
        }

        // Frozen desktop frame
        Image {
            anchors.fill: parent
            source: ScreenshotTool.freezeSeq > 0 ? ("file://" + ScreenshotTool.freezePath + "?" + ScreenshotTool.freezeSeq) : ""
            cache: false
            fillMode: Image.Stretch
        }

        // 4-sided dimmed scrim around selection
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: 0; y: 0
            width: parent.width
            height: Math.max(0, overlayRoot.selY)
            color: Qt.rgba(0, 0, 0, 0.52)
        }
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: 0; y: overlayRoot.selY + overlayRoot.selH
            width: parent.width
            height: Math.max(0, parent.height - (overlayRoot.selY + overlayRoot.selH))
            color: Qt.rgba(0, 0, 0, 0.52)
        }
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: 0; y: overlayRoot.selY
            width: Math.max(0, overlayRoot.selX)
            height: overlayRoot.selH
            color: Qt.rgba(0, 0, 0, 0.52)
        }
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: overlayRoot.selX + overlayRoot.selW; y: overlayRoot.selY
            width: Math.max(0, parent.width - (overlayRoot.selX + overlayRoot.selW))
            height: overlayRoot.selH
            color: Qt.rgba(0, 0, 0, 0.52)
        }

        // Fullscreen dim when in color mode
        Rectangle {
            visible: overlayRoot.mode === "color"
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.15)
        }

        // Fullscreen guide lines extending from selection edges
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: 0; y: overlayRoot.selY
            width: parent.width; height: 1
            color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.16)
        }
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: 0; y: overlayRoot.selY + overlayRoot.selH
            width: parent.width; height: 1
            color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.16)
        }
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: overlayRoot.selX; y: 0
            width: 1; height: parent.height
            color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.16)
        }
        Rectangle {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: overlayRoot.selX + overlayRoot.selW; y: 0
            width: 1; height: parent.height
            color: Qt.rgba(ThemeDaemon.textPrimary.r, ThemeDaemon.textPrimary.g, ThemeDaemon.textPrimary.b, 0.16)
        }

        // Interactive Mouse Canvas
        MouseArea {
            id: canvasMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: overlayRoot.cursorForHit(overlayRoot.dragKind !== "none" ? overlayRoot.dragKind : overlayRoot.hitHandle(mouseX, mouseY))

            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) {
                    ScreenshotTool.closeOverlay();
                    return;
                }
                if (overlayRoot.mode === "color") {
                    ScreenshotTool.executeAction("color", mouse.x, mouse.y, 1, 1);
                    return;
                }
                if (overlayRoot.mode === "window") {
                    overlayRoot.snapWindowAt(mouse.x, mouse.y);
                    if (overlayRoot.hasSelection) {
                        ScreenshotTool.executeAction("capture", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                    }
                    return;
                }
                if (overlayRoot.mode === "screen") {
                    ScreenshotTool.executeAction("capture", 0, 0, overlayRoot.width, overlayRoot.height);
                    return;
                }

                var hit = overlayRoot.hitHandle(mouse.x, mouse.y);
                overlayRoot.dragKind = hit;
                overlayRoot.startMouseX = mouse.x;
                overlayRoot.startMouseY = mouse.y;
                overlayRoot.origX = overlayRoot.selX;
                overlayRoot.origY = overlayRoot.selY;
                overlayRoot.origW = overlayRoot.selW;
                overlayRoot.origH = overlayRoot.selH;
                if (hit === "draw") {
                    overlayRoot.selX = mouse.x;
                    overlayRoot.selY = mouse.y;
                    overlayRoot.selW = 0;
                    overlayRoot.selH = 0;
                }
            }

            onPositionChanged: mouse => {
                if (overlayRoot.mode === "window" && !pressed) {
                    overlayRoot.snapWindowAt(mouse.x, mouse.y);
                    return;
                }
                if (!pressed || overlayRoot.dragKind === "none") return;

                var dx = mouse.x - overlayRoot.startMouseX;
                var dy = mouse.y - overlayRoot.startMouseY;
                var k = overlayRoot.dragKind;

                if (k === "draw") {
                    overlayRoot.selX = Math.min(overlayRoot.startMouseX, mouse.x);
                    overlayRoot.selY = Math.min(overlayRoot.startMouseY, mouse.y);
                    overlayRoot.selW = Math.abs(dx);
                    overlayRoot.selH = Math.abs(dy);
                } else if (k === "move") {
                    overlayRoot.selX = overlayRoot.origX + dx;
                    overlayRoot.selY = overlayRoot.origY + dy;
                    overlayRoot.clampSelection();
                } else {
                    var nx = overlayRoot.origX;
                    var ny = overlayRoot.origY;
                    var nw = overlayRoot.origW;
                    var nh = overlayRoot.origH;
                    if (k === "tl" || k === "l" || k === "bl") {
                        nx = Math.min(overlayRoot.origX + overlayRoot.origW - 12, overlayRoot.origX + dx);
                        nw = overlayRoot.origW - (nx - overlayRoot.origX);
                    }
                    if (k === "tr" || k === "r" || k === "br") {
                        nw = Math.max(12, overlayRoot.origW + dx);
                    }
                    if (k === "tl" || k === "t" || k === "tr") {
                        ny = Math.min(overlayRoot.origY + overlayRoot.origH - 12, overlayRoot.origY + dy);
                        nh = overlayRoot.origH - (ny - overlayRoot.origY);
                    }
                    if (k === "bl" || k === "b" || k === "br") {
                        nh = Math.max(12, overlayRoot.origH + dy);
                    }
                    overlayRoot.selX = Math.max(0, nx);
                    overlayRoot.selY = Math.max(0, ny);
                    overlayRoot.selW = Math.min(overlayRoot.width - overlayRoot.selX, nw);
                    overlayRoot.selH = Math.min(overlayRoot.height - overlayRoot.selY, nh);
                }
            }

            onReleased: {
                overlayRoot.dragKind = "none";
            }
        }

        // Selection Box Border + 8 Handles + Dimension Badge
        Item {
            visible: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            x: overlayRoot.selX
            y: overlayRoot.selY
            width: overlayRoot.selW
            height: overlayRoot.selH

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: ThemeDaemon.accent
                border.width: 2
            }

            // Dimension badge inside selection
            Rectangle {
                visible: overlayRoot.selW > 90 && overlayRoot.selH > 36
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: inlineDimTxt.implicitWidth + 14
                height: 22
                radius: 6
                color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.85)
                border.color: ThemeDaemon.borderSoft
                border.width: 1

                Text {
                    id: inlineDimTxt
                    anchors.centerIn: parent
                    text: Math.round(overlayRoot.selW) + " × " + Math.round(overlayRoot.selH)
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }

            // 8 Resize Handles
            Repeater {
                model: overlayRoot.mode === "region" ? [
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
                    width: 8
                    height: 8
                    radius: 4
                    color: ThemeDaemon.accent
                    border.color: ThemeDaemon.bgBase
                    border.width: 1.5
                }
            }
        }

        // Bottom Floating Toolbar (lyne-dots style)
        Rectangle {
            id: toolbarCard
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            width: toolbarCol.implicitWidth + 24
            height: toolbarCol.implicitHeight + 18
            radius: 14
            color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.94)
            border.color: ThemeDaemon.border
            border.width: 1

            // Block canvas MouseArea underneath toolbar
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: toolbarCol
                anchors.centerIn: parent
                spacing: 7

                RowLayout {
                    spacing: 6

                    // Mode Tabs Pill
                    Rectangle {
                        height: 32
                        width: modeRow.implicitWidth + 8
                        radius: 8
                        color: ThemeDaemon.bgPill
                        border.color: ThemeDaemon.borderSoft
                        border.width: 1

                        RowLayout {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 3

                            Repeater {
                                model: [
                                    { id: "region", label: "Region", icon: "󰩭" },
                                    { id: "window", label: "Window", icon: "󰖯" },
                                    { id: "screen", label: "Screen", icon: "󰍹" },
                                    { id: "color",  label: "Color",  icon: "󰌁" }
                                ]

                                delegate: Rectangle {
                                    id: modeBtn
                                    required property var modelData
                                    readonly property bool active: overlayRoot.mode === modelData.id

                                    height: 26
                                    width: modeBtnRow.implicitWidth + 14
                                    radius: 6
                                    color: active
                                        ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.22)
                                        : (modeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent")
                                    border.color: active ? ThemeDaemon.accent : "transparent"
                                    border.width: active ? 1 : 0

                                    RowLayout {
                                        id: modeBtnRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        Text {
                                            text: modeBtn.modelData.icon
                                            color: modeBtn.active ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 12
                                        }

                                        Text {
                                            text: modeBtn.modelData.label
                                            color: modeBtn.active ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                            font.pixelSize: 11
                                            font.weight: modeBtn.active ? Font.DemiBold : Font.Normal
                                        }
                                    }

                                    MouseArea {
                                        id: modeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: overlayRoot.setMode(modeBtn.modelData.id)
                                    }
                                }
                            }
                        }
                    }

                    // Dimensions readout
                    Text {
                        visible: overlayRoot.mode !== "color"
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6
                        text: Math.round(overlayRoot.selW) + " × " + Math.round(overlayRoot.selH)
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    // Capture button (accent)
                    Rectangle {
                        visible: overlayRoot.mode !== "color"
                        height: 32
                        width: capRow.implicitWidth + 18
                        radius: 8
                        color: capMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent

                        RowLayout {
                            id: capRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "✓"
                                color: ThemeDaemon.bgBase
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                            Text {
                                text: "Capture"
                                color: ThemeDaemon.bgBase
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }

                        MouseArea {
                            id: capMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (overlayRoot.hasSelection) {
                                    ScreenshotTool.executeAction("capture", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                                }
                            }
                        }
                    }

                    // Edit button
                    Rectangle {
                        visible: overlayRoot.mode !== "color"
                        height: 32
                        width: editRow.implicitWidth + 16
                        radius: 8
                        color: editMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        border.color: ThemeDaemon.borderSoft
                        border.width: 1

                        RowLayout {
                            id: editRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "󰏫"
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }
                            Text {
                                text: "Edit"
                                color: ThemeDaemon.textPrimary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        MouseArea {
                            id: editMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (overlayRoot.hasSelection) {
                                    ScreenshotTool.executeAction("edit", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                                }
                            }
                        }
                    }

                    // Text (OCR) button
                    Rectangle {
                        visible: overlayRoot.mode !== "color"
                        height: 32
                        width: ocrRow.implicitWidth + 16
                        radius: 8
                        color: ocrMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        border.color: ThemeDaemon.borderSoft
                        border.width: 1

                        RowLayout {
                            id: ocrRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                text: "󰊄"
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }
                            Text {
                                text: "Text"
                                color: ThemeDaemon.textPrimary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        MouseArea {
                            id: ocrMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (overlayRoot.hasSelection) {
                                    ScreenshotTool.executeAction("text", overlayRoot.selX, overlayRoot.selY, overlayRoot.selW, overlayRoot.selH);
                                }
                            }
                        }
                    }

                    // Reset button
                    Rectangle {
                        visible: overlayRoot.mode !== "color"
                        width: 28
                        height: 28
                        radius: 7
                        color: resetMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰕌"
                            color: ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: overlayRoot.resetSelection()
                        }
                    }

                    // Close button
                    Rectangle {
                        width: 28
                        height: 28
                        radius: 7
                        color: closeMouse.containsMouse ? Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.25) : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: closeMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textSecondary
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ScreenshotTool.closeOverlay()
                        }
                    }
                }

                // Keyboard shortcut hints row
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: overlayRoot.mode === "color"
                        ? "click anywhere to copy #hex  •  esc cancel"
                        : "↵ capture  •  E edit  •  T text  •  ←↑↓→ move  •  ctrl resize  •  shift ×10  •  esc cancel"
                    color: ThemeDaemon.textMuted
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 9
                }
            }
        }
    }
}
