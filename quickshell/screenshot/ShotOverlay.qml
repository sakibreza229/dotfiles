import QtQuick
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

    WlrLayershell.namespace: "quickshell-lucidshot"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: ScreenshotTool.overlayOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string mode: "shot"       // "shot" | "record" | "text" | "color"
    property string target: "region"   // "region" | "window" | "screen"
    property string phase: "select"    // "select" | "mark"
    property int delaySec: 0

    property real selX: 0
    property real selY: 0
    property real selW: 0
    property real selH: 0

    property string dragKind: "none"
    property real startMouseX: 0
    property real startMouseY: 0
    property real origX: 0
    property real origY: 0
    property real origW: 0
    property real origH: 0

    property real cursorX: 0
    property real cursorY: 0
    property bool mouseActive: false
    property bool countdownRunning: false

    readonly property bool hasSelection: selW >= 6 && selH >= 6
    readonly property string freezeUrl: ScreenshotTool.freezeSeq > 0
        ? ("file://" + ScreenshotTool.freezePath + "?" + ScreenshotTool.freezeSeq)
        : ""

    onVisibleChanged: {
        if (visible) {
            mode = ScreenshotTool.initialMode || "shot";
            target = "region";
            phase = "select";
            dragKind = "none";
            countdown.cancel();
            countdownRunning = false;
            marks.clearAll();
            if (width > 0 && height > 0) {
                initDefaultSelection();
            }
            keyScope.forceActiveFocus();
        } else {
            selW = 0;
            selH = 0;
        }
    }

    onWidthChanged: {
        if (visible && width > 0 && height > 0 && !hasSelection) initDefaultSelection();
    }
    onHeightChanged: {
        if (visible && width > 0 && height > 0 && !hasSelection) initDefaultSelection();
    }

    function initDefaultSelection() {
        selW = Math.round(width * 0.45);
        selH = Math.round(height * 0.45);
        selX = Math.round((width - selW) / 2);
        selY = Math.round((height - selH) / 2);
    }

    function setTarget(t) {
        target = t;
        if (t === "screen") {
            selX = 0;
            selY = 0;
            selW = width;
            selH = height;
        } else if (t === "region" && !hasSelection) {
            initDefaultSelection();
        }
    }

    function clampSelection() {
        selW = Math.max(12, Math.min(width, selW));
        selH = Math.max(12, Math.min(height, selH));
        selX = Math.max(0, Math.min(width - selW, selX));
        selY = Math.max(0, Math.min(height - selH, selY));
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

    function hitHandle(mx, my) {
        if (!hasSelection || target !== "region") return "draw";
        var pad = 11;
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
        if (target === "window") return Qt.PointingHandCursor;
        if (kind === "tl" || kind === "br") return Qt.SizeFDiagCursor;
        if (kind === "tr" || kind === "bl") return Qt.SizeBDiagCursor;
        if (kind === "t" || kind === "b") return Qt.SizeVerCursor;
        if (kind === "l" || kind === "r") return Qt.SizeHorCursor;
        if (kind === "move") return Qt.SizeAllCursor;
        return Qt.CrossCursor;
    }

    function triggerCapture() {
        if (mode === "color") {
            ScreenshotTool.executeAction("color", cursorX, cursorY, 1, 1);
            return;
        }
        if (!hasSelection) return;

        if (delaySec > 0 && !countdownRunning) {
            countdownRunning = true;
            countdown.start(delaySec);
            return;
        }
        commitAction();
    }

    function commitAction() {
        countdownRunning = false;
        if (mode === "text") {
            ScreenshotTool.executeAction("text", selX, selY, selW, selH);
            return;
        }
        if (mode === "record") {
            ScreenshotTool.closeOverlay();
            var regionGeom = Math.round(selW) + "x" + Math.round(selH) + "+" + Math.round(selX) + "+" + Math.round(selY);
            ScreenshotTool.startRecording(target, regionGeom);
            return;
        }
        // Shot mode: if user drew annotations, composite stageCanvas before saving!
        if (marks.hasMarks) {
            marks.commitText();
            stageCanvas.grabToImage(function(result) {
                var annotPath = "/tmp/qs_annotated.png";
                result.saveToFile(annotPath);
                ScreenshotTool.executeAnnotated(annotPath, selX, selY, selW, selH);
            });
        } else {
            ScreenshotTool.executeAction("capture", selX, selY, selW, selH);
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
                if (overlayRoot.countdownRunning) {
                    countdown.cancel();
                    overlayRoot.countdownRunning = false;
                } else if (overlayRoot.phase === "mark") {
                    overlayRoot.phase = "select";
                } else {
                    ScreenshotTool.closeOverlay();
                }
                event.accepted = true;
            } else if (ctrl && event.key === Qt.Key_Z && overlayRoot.phase === "mark") {
                marks.undo();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                overlayRoot.triggerCapture();
                event.accepted = true;
            } else if (event.key === Qt.Key_S && overlayRoot.phase === "select") {
                overlayRoot.mode = "shot";
                event.accepted = true;
            } else if (event.key === Qt.Key_R && overlayRoot.phase === "select") {
                overlayRoot.mode = "record";
                event.accepted = true;
            } else if (event.key === Qt.Key_T && overlayRoot.phase === "select") {
                overlayRoot.mode = "text";
                event.accepted = true;
            } else if (event.key === Qt.Key_C && overlayRoot.phase === "select") {
                overlayRoot.mode = "color";
                event.accepted = true;
            } else if (event.key === Qt.Key_E && overlayRoot.mode === "shot" && overlayRoot.hasSelection) {
                overlayRoot.phase = overlayRoot.phase === "mark" ? "select" : "mark";
                event.accepted = true;
            } else if (event.key === Qt.Key_Left) {
                if (ctrl) overlayRoot.selW -= step; else overlayRoot.selX -= step;
                overlayRoot.clampSelection();
                event.accepted = true;
            } else if (event.key === Qt.Key_Right) {
                if (ctrl) overlayRoot.selW += step; else overlayRoot.selX += step;
                overlayRoot.clampSelection();
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                if (ctrl) overlayRoot.selH -= step; else overlayRoot.selY -= step;
                overlayRoot.clampSelection();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                if (ctrl) overlayRoot.selH += step; else overlayRoot.selY += step;
                overlayRoot.clampSelection();
                event.accepted = true;
            }
        }

        // Composite target for frozen desktop + markup annotations
        Item {
            id: stageCanvas
            anchors.fill: parent

            Image {
                anchors.fill: parent
                source: overlayRoot.freezeUrl
                cache: false
                fillMode: Image.Stretch
            }

            ShotMarks {
                id: marks
                x: overlayRoot.selX
                y: overlayRoot.selY
                width: overlayRoot.selW
                height: overlayRoot.selH
                active: overlayRoot.phase === "mark"
            }
        }

        // Scrim + border + 8 resize handles + dimension badge
        ShotFrame {
            selX: overlayRoot.selX
            selY: overlayRoot.selY
            selW: overlayRoot.selW
            selH: overlayRoot.selH
            active: overlayRoot.hasSelection && overlayRoot.mode !== "color"
            showDim: overlayRoot.mode !== "color"
            showHandles: overlayRoot.phase === "select" && overlayRoot.target === "region" && overlayRoot.mode !== "color"
        }

        // Selection / Window / Color Mouse Canvas
        MouseArea {
            id: canvasMouse
            anchors.fill: parent
            enabled: overlayRoot.phase === "select" || marks.tool === "move"
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: overlayRoot.cursorForHit(overlayRoot.dragKind !== "none" ? overlayRoot.dragKind : overlayRoot.hitHandle(mouseX, mouseY))

            onEntered: overlayRoot.mouseActive = true
            onExited: overlayRoot.mouseActive = false

            onPressed: mouse => {
                overlayRoot.cursorX = mouse.x;
                overlayRoot.cursorY = mouse.y;
                if (mouse.button === Qt.RightButton) {
                    ScreenshotTool.closeOverlay();
                    return;
                }
                if (overlayRoot.mode === "color") {
                    ScreenshotTool.executeAction("color", mouse.x, mouse.y, 1, 1);
                    return;
                }
                if (overlayRoot.target === "window") {
                    overlayRoot.snapWindowAt(mouse.x, mouse.y);
                    return;
                }
                if (overlayRoot.target === "screen") {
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
                overlayRoot.cursorX = mouse.x;
                overlayRoot.cursorY = mouse.y;
                overlayRoot.mouseActive = true;

                if (overlayRoot.target === "window" && !pressed) {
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

        // Magnifier Loupe (active in color mode or while drawing/resizing)
        ShotLoupe {
            freezeSource: overlayRoot.freezeUrl
            cursorX: overlayRoot.cursorX
            cursorY: overlayRoot.cursorY
            screenW: overlayRoot.width
            screenH: overlayRoot.height
            active: overlayRoot.mouseActive && (
                overlayRoot.mode === "color" ||
                (overlayRoot.dragKind !== "none" && overlayRoot.dragKind !== "move")
            )
        }

        // Self-timer countdown badge
        ShotCountdown {
            id: countdown
            onFinished: overlayRoot.commitAction()
        }

        // LucidShot Floating M3 Toolbar + FAB
        ShotToolbar {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28

            mode: overlayRoot.mode
            target: overlayRoot.target
            phase: overlayRoot.phase
            delaySec: overlayRoot.delaySec
            fps: ScreenshotTool.fps
            markTool: marks.tool
            markColor: marks.strokeColor
            canCapture: overlayRoot.hasSelection
            canUndo: marks.hasMarks

            onModeSelected: m => {
                overlayRoot.mode = m;
                if (m !== "shot") overlayRoot.phase = "select";
            }
            onTargetSelected: t => overlayRoot.setTarget(t)
            onDelayCycled: {
                if (overlayRoot.delaySec === 0) overlayRoot.delaySec = 3;
                else if (overlayRoot.delaySec === 3) overlayRoot.delaySec = 5;
                else overlayRoot.delaySec = 0;
            }
            onFpsCycled: ScreenshotTool.fps = (ScreenshotTool.fps === 60 ? 30 : 60)
            onEnterMarkup: overlayRoot.phase = "mark"
            onExitMarkup: overlayRoot.phase = "select"
            onMarkToolSelected: t => {
                marks.commitText();
                marks.tool = t;
            }
            onMarkColorSelected: c => marks.strokeColor = c
            onUndoRequested: marks.undo()
            onActionRequested: overlayRoot.triggerCapture()
            onCloseRequested: ScreenshotTool.closeOverlay()
        }
    }
}
