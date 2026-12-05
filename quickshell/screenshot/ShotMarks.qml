import QtQuick
import "../daemon/theme"

Item {
    id: marksRoot

    property string tool: "move" // "move" | "pen" | "hl" | "arrow" | "rect" | "oval" | "text" | "step" | "redact"
    property color strokeColor: ThemeDaemon.accentRed
    property int strokeWidth: 3
    property bool active: false

    property var shapes: []
    property var currentShape: null
    property int stepCounter: 0
    property bool typingText: false
    property real textX: 0
    property real textY: 0

    readonly property bool hasMarks: shapes.length > 0

    function undo() {
        if (shapes.length === 0) return;
        var last = shapes[shapes.length - 1];
        if (last && last.type === "step" && stepCounter > 0) stepCounter -= 1;
        shapes = shapes.slice(0, shapes.length - 1);
        canvas.requestPaint();
    }

    function clearAll() {
        shapes = [];
        currentShape = null;
        stepCounter = 0;
        typingText = false;
        textBox.text = "";
        canvas.requestPaint();
    }

    function commitText() {
        if (!typingText) return;
        var txt = textBox.text.trim();
        if (txt.length > 0) {
            shapes = shapes.concat([{
                type: "text",
                x: textX,
                y: textY,
                text: txt,
                color: strokeColor.toString(),
                size: 16
            }]);
            canvas.requestPaint();
        }
        typingText = false;
        textBox.text = "";
    }

    Canvas {
        id: canvas
        anchors.fill: parent

        function drawShape(ctx, s) {
            if (!s) return;
            ctx.save();
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            if (s.type === "pen" || s.type === "hl") {
                if (!s.pts || s.pts.length < 2) { ctx.restore(); return; }
                ctx.globalAlpha = s.type === "hl" ? 0.36 : 1.0;
                ctx.strokeStyle = s.color;
                ctx.lineWidth = s.type === "hl" ? 16 : s.width;
                ctx.beginPath();
                ctx.moveTo(s.pts[0].x, s.pts[0].y);
                for (var i = 1; i < s.pts.length; i++) {
                    ctx.lineTo(s.pts[i].x, s.pts[i].y);
                }
                ctx.stroke();
            } else if (s.type === "rect") {
                ctx.strokeStyle = s.color;
                ctx.lineWidth = s.width;
                ctx.strokeRect(s.x, s.y, s.w, s.h);
            } else if (s.type === "oval") {
                ctx.strokeStyle = s.color;
                ctx.lineWidth = s.width;
                ctx.beginPath();
                ctx.ellipse(s.x, s.y, s.w, s.h);
                ctx.stroke();
            } else if (s.type === "redact") {
                ctx.fillStyle = "#0b0b12";
                ctx.fillRect(s.x, s.y, s.w, s.h);
            } else if (s.type === "arrow") {
                ctx.strokeStyle = s.color;
                ctx.fillStyle = s.color;
                ctx.lineWidth = s.width;
                var dx = s.x2 - s.x1;
                var dy = s.y2 - s.y1;
                var ang = Math.atan2(dy, dx);
                var head = 12 + s.width;
                ctx.beginPath();
                ctx.moveTo(s.x1, s.y1);
                ctx.lineTo(s.x2, s.y2);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(s.x2, s.y2);
                ctx.lineTo(s.x2 - head * Math.cos(ang - 0.45), s.y2 - head * Math.sin(ang - 0.45));
                ctx.lineTo(s.x2 - head * Math.cos(ang + 0.45), s.y2 - head * Math.sin(ang + 0.45));
                ctx.closePath();
                ctx.fill();
            } else if (s.type === "step") {
                ctx.fillStyle = s.color;
                ctx.beginPath();
                ctx.arc(s.x, s.y, 13, 0, Math.PI * 2);
                ctx.fill();
                ctx.fillStyle = "#11111b";
                ctx.font = "bold 13px 'JetBrainsMono Nerd Font'";
                ctx.textAlign = "center";
                ctx.textBaseline = "middle";
                ctx.fillText(String(s.num), s.x, s.y + 0.5);
            } else if (s.type === "text") {
                ctx.fillStyle = s.color;
                ctx.font = "bold " + s.size + "px 'JetBrainsMono Nerd Font'";
                ctx.textBaseline = "top";
                ctx.fillText(s.text, s.x, s.y);
            }
            ctx.restore();
        }

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            for (var i = 0; i < marksRoot.shapes.length; i++) {
                drawShape(ctx, marksRoot.shapes[i]);
            }
            if (marksRoot.currentShape) {
                drawShape(ctx, marksRoot.currentShape);
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: marksRoot.active && marksRoot.tool !== "move"
        cursorShape: marksRoot.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor

        onPressed: mouse => {
            if (marksRoot.typingText) marksRoot.commitText();
            var t = marksRoot.tool;
            if (t === "text") {
                marksRoot.textX = mouse.x;
                marksRoot.textY = mouse.y;
                marksRoot.typingText = true;
                textBox.forceActiveFocus();
                return;
            }
            if (t === "step") {
                marksRoot.stepCounter += 1;
                marksRoot.shapes = marksRoot.shapes.concat([{
                    type: "step",
                    x: mouse.x,
                    y: mouse.y,
                    num: marksRoot.stepCounter,
                    color: marksRoot.strokeColor.toString()
                }]);
                canvas.requestPaint();
                return;
            }
            if (t === "pen" || t === "hl") {
                marksRoot.currentShape = {
                    type: t,
                    color: marksRoot.strokeColor.toString(),
                    width: marksRoot.strokeWidth,
                    pts: [{ x: mouse.x, y: mouse.y }]
                };
            } else if (t === "arrow") {
                marksRoot.currentShape = {
                    type: "arrow",
                    color: marksRoot.strokeColor.toString(),
                    width: marksRoot.strokeWidth,
                    x1: mouse.x, y1: mouse.y,
                    x2: mouse.x, y2: mouse.y
                };
            } else {
                marksRoot.currentShape = {
                    type: t,
                    color: marksRoot.strokeColor.toString(),
                    width: marksRoot.strokeWidth,
                    ox: mouse.x, oy: mouse.y,
                    x: mouse.x, y: mouse.y, w: 0, h: 0
                };
            }
            canvas.requestPaint();
        }

        onPositionChanged: mouse => {
            if (!pressed || !marksRoot.currentShape) return;
            var s = marksRoot.currentShape;
            if (s.type === "pen" || s.type === "hl") {
                s.pts.push({ x: mouse.x, y: mouse.y });
            } else if (s.type === "arrow") {
                s.x2 = mouse.x;
                s.y2 = mouse.y;
            } else {
                s.x = Math.min(s.ox, mouse.x);
                s.y = Math.min(s.oy, mouse.y);
                s.w = Math.abs(mouse.x - s.ox);
                s.h = Math.abs(mouse.y - s.oy);
            }
            canvas.requestPaint();
        }

        onReleased: {
            if (!marksRoot.currentShape) return;
            marksRoot.shapes = marksRoot.shapes.concat([marksRoot.currentShape]);
            marksRoot.currentShape = null;
            canvas.requestPaint();
        }
    }

    // Inline text input box for Text annotation
    Rectangle {
        visible: marksRoot.typingText
        x: Math.max(4, Math.min(parent.width - width - 4, marksRoot.textX))
        y: Math.max(4, Math.min(parent.height - height - 4, marksRoot.textY))
        width: Math.max(120, textBox.implicitWidth + 16)
        height: 28
        radius: 6
        color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.9)
        border.color: marksRoot.strokeColor
        border.width: 1

        TextInput {
            id: textBox
            anchors {
                fill: parent
                leftMargin: 8
                rightMargin: 8
            }
            verticalAlignment: TextInput.AlignVCenter
            color: marksRoot.strokeColor
            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
            font.pixelSize: 13
            font.weight: Font.Bold
            Keys.onReturnPressed: marksRoot.commitText()
            Keys.onEscapePressed: {
                marksRoot.typingText = false;
                text = "";
            }
        }
    }
}
