import QtQuick

Canvas {
    id: icon

    property string name: ""
    property color color: "#cdd6f4"
    property int size: 13
    property int level: 2

    width: size
    height: size
    antialiasing: true

    onNameChanged: requestPaint()
    onColorChanged: requestPaint()
    onLevelChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        ctx.strokeStyle = icon.color.toString();
        ctx.fillStyle = icon.color.toString();
        ctx.lineCap = "round";
        ctx.lineJoin = "round";

        var s = Math.min(width, height) / 16.0;
        ctx.scale(s, s);
        ctx.lineWidth = 1.6;

        switch (icon.name) {
        case "chevron-left":
            ctx.beginPath();
            ctx.moveTo(10, 3.5);
            ctx.lineTo(5.5, 8);
            ctx.lineTo(10, 12.5);
            ctx.stroke();
            break;

        case "chevron-right":
            ctx.beginPath();
            ctx.moveTo(6, 3.5);
            ctx.lineTo(10.5, 8);
            ctx.lineTo(6, 12.5);
            ctx.stroke();
            break;

        case "chevron-down":
            ctx.beginPath();
            ctx.moveTo(3.5, 6);
            ctx.lineTo(8, 10.5);
            ctx.lineTo(12.5, 6);
            ctx.stroke();
            break;

        case "chevron-up":
            ctx.beginPath();
            ctx.moveTo(3.5, 10);
            ctx.lineTo(8, 5.5);
            ctx.lineTo(12.5, 10);
            ctx.stroke();
            break;

        case "ethernet":
            ctx.beginPath();
            // vertical cable line
            ctx.moveTo(8, 2.5); ctx.lineTo(8, 5.5);
            // top connector bar
            ctx.moveTo(4.5, 5.5); ctx.lineTo(11.5, 5.5);
            // left and right legs
            ctx.moveTo(4.5, 5.5); ctx.lineTo(4.5, 9.0);
            ctx.moveTo(11.5, 5.5); ctx.lineTo(11.5, 9.0);
            // bottom connector
            ctx.moveTo(3.5, 9.0); ctx.lineTo(12.5, 9.0);
            ctx.moveTo(3.5, 9.0); ctx.lineTo(3.5, 12.0);
            ctx.moveTo(12.5, 9.0); ctx.lineTo(12.5, 12.0);
            ctx.moveTo(3.5, 12.0); ctx.lineTo(12.5, 12.0);
            // pin lines inside plug
            ctx.moveTo(5.5, 9.0); ctx.lineTo(5.5, 11.5);
            ctx.moveTo(7.0, 9.0); ctx.lineTo(7.0, 11.5);
            ctx.moveTo(9.0, 9.0); ctx.lineTo(9.0, 11.5);
            ctx.moveTo(10.5, 9.0); ctx.lineTo(10.5, 11.5);
            ctx.stroke();
            break;

        case "ethernet-off":
            // same but with a diagonal strike-through
            ctx.beginPath();
            ctx.moveTo(8, 2.5); ctx.lineTo(8, 5.5);
            ctx.moveTo(4.5, 5.5); ctx.lineTo(11.5, 5.5);
            ctx.moveTo(4.5, 5.5); ctx.lineTo(4.5, 9.0);
            ctx.moveTo(11.5, 5.5); ctx.lineTo(11.5, 9.0);
            ctx.moveTo(3.5, 9.0); ctx.lineTo(12.5, 9.0);
            ctx.moveTo(3.5, 9.0); ctx.lineTo(3.5, 12.0);
            ctx.moveTo(12.5, 9.0); ctx.lineTo(12.5, 12.0);
            ctx.moveTo(3.5, 12.0); ctx.lineTo(12.5, 12.0);
            ctx.stroke();
            ctx.lineWidth = 1.4;
            ctx.beginPath();
            ctx.moveTo(3.0, 3.0); ctx.lineTo(13.0, 13.0);
            ctx.stroke();
            break;

        case "wifi":
            ctx.beginPath();
            ctx.arc(8, 12.5, 1.1, 0, Math.PI * 2);
            ctx.fill();
            if (icon.level >= 1) {
                ctx.beginPath();
                ctx.arc(8, 12.5, 4.0, -Math.PI * 0.78, -Math.PI * 0.22);
                ctx.stroke();
            }
            if (icon.level >= 2) {
                ctx.beginPath();
                ctx.arc(8, 12.5, 7.2, -Math.PI * 0.80, -Math.PI * 0.20);
                ctx.stroke();
            }
            if (icon.level >= 3) {
                ctx.beginPath();
                ctx.arc(8, 12.5, 10.4, -Math.PI * 0.82, -Math.PI * 0.18);
                ctx.stroke();
            }
            break;

        case "wifi-off":
            ctx.beginPath();
            ctx.arc(8, 12.5, 1.0, 0, Math.PI * 2);
            ctx.fill();
            ctx.beginPath();
            ctx.arc(8, 12.5, 5.2, -Math.PI * 0.78, -Math.PI * 0.22);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(2.5, 2.5);
            ctx.lineTo(13.5, 13.5);
            ctx.stroke();
            break;

        case "bluetooth":
            ctx.beginPath();
            ctx.moveTo(5, 5);
            ctx.lineTo(11.5, 10.5);
            ctx.lineTo(8, 13.8);
            ctx.lineTo(8, 2.2);
            ctx.lineTo(11.5, 5.5);
            ctx.lineTo(5, 11);
            ctx.stroke();
            break;

        case "bluetooth-off":
            ctx.beginPath();
            ctx.moveTo(8, 2.2);
            ctx.lineTo(11.5, 5.5);
            ctx.lineTo(8, 8.5);
            ctx.moveTo(8, 11.5);
            ctx.lineTo(8, 13.8);
            ctx.lineTo(10.5, 11.5);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(2.5, 2.5);
            ctx.lineTo(13.5, 13.5);
            ctx.stroke();
            break;

        case "mic":
            ctx.beginPath();
            ctx.roundedRect(5.8, 2, 4.4, 7.5, 2.2, 2.2);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 7.5, 4.8, 0.15, Math.PI - 0.15);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(8, 12.3);
            ctx.lineTo(8, 14.3);
            ctx.moveTo(5.5, 14.3);
            ctx.lineTo(10.5, 14.3);
            ctx.stroke();
            break;

        case "mic-off":
            ctx.beginPath();
            ctx.roundedRect(5.8, 2, 4.4, 7.5, 2.2, 2.2);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(8, 12.3);
            ctx.lineTo(8, 14.3);
            ctx.moveTo(2.5, 2.5);
            ctx.lineTo(13.5, 13.5);
            ctx.stroke();
            break;

        case "sun":
            ctx.beginPath();
            ctx.arc(8, 8, 3.0, 0, Math.PI * 2);
            ctx.stroke();
            for (var i = 0; i < 8; i++) {
                var a = (i * Math.PI) / 4;
                ctx.beginPath();
                ctx.moveTo(8 + Math.cos(a) * 4.9, 8 + Math.sin(a) * 4.9);
                ctx.lineTo(8 + Math.cos(a) * 6.5, 8 + Math.sin(a) * 6.5);
                ctx.stroke();
            }
            break;

        case "volume":
            ctx.beginPath();
            ctx.moveTo(2.2, 6.2);
            ctx.lineTo(4.8, 6.2);
            ctx.lineTo(8.2, 3.3);
            ctx.lineTo(8.2, 12.7);
            ctx.lineTo(4.8, 9.8);
            ctx.lineTo(2.2, 9.8);
            ctx.closePath();
            ctx.stroke();
            if (icon.level >= 1) {
                ctx.beginPath();
                ctx.arc(8.6, 8, 2.8, -0.65, 0.65);
                ctx.stroke();
            }
            if (icon.level >= 2) {
                ctx.beginPath();
                ctx.arc(8.6, 8, 5.2, -0.75, 0.75);
                ctx.stroke();
            }
            break;

        case "volume-muted":
            ctx.beginPath();
            ctx.moveTo(2.2, 6.2);
            ctx.lineTo(4.8, 6.2);
            ctx.lineTo(8.2, 3.3);
            ctx.lineTo(8.2, 12.7);
            ctx.lineTo(4.8, 9.8);
            ctx.lineTo(2.2, 9.8);
            ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(10.8, 5.8);
            ctx.lineTo(14.2, 10.2);
            ctx.moveTo(14.2, 5.8);
            ctx.lineTo(10.8, 10.2);
            ctx.stroke();
            break;

        case "bell":
            ctx.beginPath();
            ctx.moveTo(12.2, 6.8);
            ctx.arc(8, 6.8, 4.2, 0, Math.PI, true);
            ctx.lineTo(3.8, 10.5);
            ctx.lineTo(2.5, 11.8);
            ctx.lineTo(13.5, 11.8);
            ctx.lineTo(12.2, 10.5);
            ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 12.6, 1.3, 0, Math.PI);
            ctx.stroke();
            break;

        case "bell-off":
            ctx.beginPath();
            ctx.moveTo(12.2, 6.8);
            ctx.arc(8, 6.8, 4.2, 0, Math.PI, true);
            ctx.lineTo(3.8, 10.5);
            ctx.lineTo(2.5, 11.8);
            ctx.lineTo(13.5, 11.8);
            ctx.lineTo(12.2, 10.5);
            ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(2.5, 2.5);
            ctx.lineTo(13.5, 13.5);
            ctx.stroke();
            break;

        case "clipboard":
            ctx.beginPath();
            ctx.roundedRect(5.5, 1.8, 5, 2.4, 1, 1);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(5.5, 3.2);
            ctx.lineTo(3.8, 3.2);
            ctx.lineTo(3.8, 14.0);
            ctx.lineTo(12.2, 14.0);
            ctx.lineTo(12.2, 3.2);
            ctx.lineTo(10.5, 3.2);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(6, 7.2);
            ctx.lineTo(10, 7.2);
            ctx.moveTo(6, 10.2);
            ctx.lineTo(10, 10.2);
            ctx.stroke();
            break;

        case "coffee":
            ctx.beginPath();
            ctx.moveTo(3, 6.5);
            ctx.lineTo(11, 6.5);
            ctx.lineTo(11, 10.8);
            ctx.arc(7, 10.8, 4, 0, Math.PI);
            ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(11, 8.6, 2.1, -Math.PI * 0.5, Math.PI * 0.5);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(5.5, 2.5);
            ctx.lineTo(5.5, 4.4);
            ctx.moveTo(8.5, 2.5);
            ctx.lineTo(8.5, 4.4);
            ctx.stroke();
            break;

        case "moon":
            ctx.beginPath();
            ctx.arc(8.5, 8, 5.2, 0.55, Math.PI * 1.55);
            ctx.arc(10.8, 5.8, 4.1, Math.PI * 1.35, 0.45, true);
            ctx.closePath();
            ctx.stroke();
            break;

        case "calendar":
            ctx.beginPath();
            ctx.roundedRect(2.4, 3.4, 11.2, 10.4, 1.6, 1.6);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(2.4, 6.8);
            ctx.lineTo(13.6, 6.8);
            ctx.moveTo(5.5, 1.8);
            ctx.lineTo(5.5, 4.2);
            ctx.moveTo(10.5, 1.8);
            ctx.lineTo(10.5, 4.2);
            ctx.stroke();
            break;

        case "clock":
            ctx.beginPath();
            ctx.arc(8, 8, 5.8, 0, Math.PI * 2);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(8, 4.8);
            ctx.lineTo(8, 8.2);
            ctx.lineTo(10.4, 9.6);
            ctx.stroke();
            break;

        case "cpu":
            ctx.beginPath();
            ctx.roundedRect(4.5, 4.5, 7, 7, 1.2, 1.2);
            ctx.stroke();
            ctx.beginPath();
            ctx.rect(6.6, 6.6, 2.8, 2.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(6.3, 2.2); ctx.lineTo(6.3, 4.5);
            ctx.moveTo(9.7, 2.2); ctx.lineTo(9.7, 4.5);
            ctx.moveTo(6.3, 11.5); ctx.lineTo(6.3, 13.8);
            ctx.moveTo(9.7, 11.5); ctx.lineTo(9.7, 13.8);
            ctx.moveTo(2.2, 6.3); ctx.lineTo(4.5, 6.3);
            ctx.moveTo(2.2, 9.7); ctx.lineTo(4.5, 9.7);
            ctx.moveTo(11.5, 6.3); ctx.lineTo(13.8, 6.3);
            ctx.moveTo(11.5, 9.7); ctx.lineTo(13.8, 9.7);
            ctx.stroke();
            break;

        case "ram":
            ctx.beginPath();
            ctx.roundedRect(2.2, 4.2, 11.6, 6.2, 1.2, 1.2);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(4.5, 10.4); ctx.lineTo(4.5, 13.0);
            ctx.moveTo(8.0, 10.4); ctx.lineTo(8.0, 13.0);
            ctx.moveTo(11.5, 10.4); ctx.lineTo(11.5, 13.0);
            ctx.moveTo(5.2, 6.5); ctx.lineTo(5.2, 8.2);
            ctx.moveTo(8.0, 6.5); ctx.lineTo(8.0, 8.2);
            ctx.moveTo(10.8, 6.5); ctx.lineTo(10.8, 8.2);
            ctx.stroke();
            break;

        case "disk":
            ctx.beginPath();
            ctx.roundedRect(2.6, 2.4, 10.8, 11.2, 1.8, 1.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(2.6, 9.8);
            ctx.lineTo(13.4, 9.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(10.5, 11.7, 0.8, 0, Math.PI * 2);
            ctx.fill();
            break;

        case "network":
            ctx.beginPath();
            ctx.moveTo(5.2, 2.5); ctx.lineTo(5.2, 11.5);
            ctx.moveTo(3.0, 9.2); ctx.lineTo(5.2, 11.5); ctx.lineTo(7.4, 9.2);
            ctx.moveTo(10.8, 13.5); ctx.lineTo(10.8, 4.5);
            ctx.moveTo(8.6, 6.8); ctx.lineTo(10.8, 4.5); ctx.lineTo(13.0, 6.8);
            ctx.stroke();
            break;

        case "music":
            ctx.beginPath();
            ctx.arc(4.8, 11.8, 1.9, 0, Math.PI * 2);
            ctx.arc(11.2, 10.6, 1.9, 0, Math.PI * 2);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(6.7, 11.8);
            ctx.lineTo(6.7, 3.6);
            ctx.lineTo(13.1, 2.4);
            ctx.lineTo(13.1, 10.6);
            ctx.stroke();
            break;

        case "play":
            ctx.beginPath();
            ctx.moveTo(4.5, 3.0);
            ctx.lineTo(12.5, 8.0);
            ctx.lineTo(4.5, 13.0);
            ctx.closePath();
            ctx.fill();
            break;

        case "pause":
            ctx.fillRect(4.2, 3.2, 2.6, 9.6);
            ctx.fillRect(9.2, 3.2, 2.6, 9.6);
            break;

        case "prev":
            ctx.fillRect(3.2, 3.5, 1.8, 9.0);
            ctx.beginPath();
            ctx.moveTo(12.5, 3.5);
            ctx.lineTo(6.0, 8.0);
            ctx.lineTo(12.5, 12.5);
            ctx.closePath();
            ctx.fill();
            break;

        case "next":
            ctx.fillRect(11.0, 3.5, 1.8, 9.0);
            ctx.beginPath();
            ctx.moveTo(3.5, 3.5);
            ctx.lineTo(10.0, 8.0);
            ctx.lineTo(3.5, 12.5);
            ctx.closePath();
            ctx.fill();
            break;

        case "power":
            ctx.beginPath();
            ctx.moveTo(8, 2.2);
            ctx.lineTo(8, 7.6);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 8.6, 4.8, -Math.PI * 0.30, Math.PI * 1.30);
            ctx.stroke();
            break;

        case "emoji":
            ctx.beginPath();
            ctx.arc(8, 8, 5.8, 0, Math.PI * 2);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(6.0, 6.6, 0.8, 0, Math.PI * 2);
            ctx.arc(10.0, 6.6, 0.8, 0, Math.PI * 2);
            ctx.fill();
            ctx.beginPath();
            ctx.arc(8, 8.2, 3.0, 0.25, Math.PI - 0.25);
            ctx.stroke();
            break;

        case "colorpicker":
            ctx.beginPath();
            ctx.moveTo(2.6, 13.4);
            ctx.lineTo(4.0, 10.6);
            ctx.lineTo(9.8, 4.8);
            ctx.lineTo(11.2, 6.2);
            ctx.lineTo(5.4, 12.0);
            ctx.closePath();
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(8.8, 3.8);
            ctx.lineTo(12.2, 7.2);
            ctx.moveTo(10.5, 4.1);
            ctx.lineTo(12.2, 2.4);
            ctx.arc(12.7, 3.3, 1.3, -Math.PI * 0.5, Math.PI * 0.5);
            ctx.lineTo(11.9, 5.5);
            ctx.stroke();
            break;

        case "grid-plus":
            ctx.beginPath();
            ctx.roundedRect(2.4, 2.4, 4.4, 4.4, 1.0, 1.0);
            ctx.roundedRect(9.2, 2.4, 4.4, 4.4, 1.0, 1.0);
            ctx.roundedRect(2.4, 9.2, 4.4, 4.4, 1.0, 1.0);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(11.4, 9.4);
            ctx.lineTo(11.4, 13.4);
            ctx.moveTo(9.4, 11.4);
            ctx.lineTo(13.4, 11.4);
            ctx.stroke();
            break;

        case "screenshot":
            ctx.beginPath();
            ctx.moveTo(2.4, 5.5); ctx.lineTo(2.4, 2.8); ctx.lineTo(5.5, 2.8);
            ctx.moveTo(10.5, 2.8); ctx.lineTo(13.6, 2.8); ctx.lineTo(13.6, 5.5);
            ctx.moveTo(2.4, 10.5); ctx.lineTo(2.4, 13.2); ctx.lineTo(5.5, 13.2);
            ctx.moveTo(10.5, 13.2); ctx.lineTo(13.6, 13.2); ctx.lineTo(13.6, 10.5);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 8, 2.2, 0, Math.PI * 2);
            ctx.stroke();
            break;

        case "record":
            ctx.beginPath();
            ctx.arc(8, 8, 5.6, 0, Math.PI * 2);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 8, 2.6, 0, Math.PI * 2);
            ctx.fill();
            break;

        case "ocr":
            ctx.beginPath();
            ctx.roundedRect(2.6, 2.6, 10.8, 10.8, 1.8, 1.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(5.2, 5.8); ctx.lineTo(10.8, 5.8);
            ctx.moveTo(8.0, 5.8); ctx.lineTo(8.0, 10.8);
            ctx.stroke();
            break;

        case "qr":
            ctx.beginPath();
            ctx.rect(2.4, 2.4, 4.2, 4.2);
            ctx.rect(9.4, 2.4, 4.2, 4.2);
            ctx.rect(2.4, 9.4, 4.2, 4.2);
            ctx.stroke();
            ctx.fillRect(9.8, 9.8, 1.8, 1.8);
            ctx.fillRect(12.0, 12.0, 1.8, 1.8);
            break;

        case "calculator":
            ctx.beginPath();
            ctx.roundedRect(3.2, 2.0, 9.6, 12.0, 1.6, 1.6);
            ctx.stroke();
            ctx.beginPath();
            ctx.rect(5.2, 4.0, 5.6, 2.2);
            ctx.stroke();
            ctx.fillRect(5.2, 8.2, 1.4, 1.4);
            ctx.fillRect(7.3, 8.2, 1.4, 1.4);
            ctx.fillRect(9.4, 8.2, 1.4, 1.4);
            ctx.fillRect(5.2, 10.6, 1.4, 1.4);
            ctx.fillRect(7.3, 10.6, 1.4, 1.4);
            ctx.fillRect(9.4, 10.6, 1.4, 1.4);
            break;

        case "flame":
            ctx.beginPath();
            ctx.moveTo(8.5, 2.0);
            ctx.quadraticCurveTo(13.2, 5.6, 12.6, 9.8);
            ctx.arc(8.0, 10.0, 4.6, 0, Math.PI);
            ctx.quadraticCurveTo(3.2, 6.8, 6.2, 4.5);
            ctx.quadraticCurveTo(6.6, 6.6, 8.2, 6.8);
            ctx.quadraticCurveTo(7.4, 4.2, 8.5, 2.0);
            ctx.stroke();
            break;

        case "balance":
            ctx.beginPath();
            ctx.moveTo(8, 2.5); ctx.lineTo(8, 13.5);
            ctx.moveTo(4.5, 13.5); ctx.lineTo(11.5, 13.5);
            ctx.moveTo(3.2, 5.2); ctx.lineTo(12.8, 5.2);
            ctx.moveTo(3.2, 5.2); ctx.lineTo(2.0, 9.5); ctx.lineTo(4.4, 9.5); ctx.closePath();
            ctx.moveTo(12.8, 5.2); ctx.lineTo(11.6, 9.5); ctx.lineTo(14.0, 9.5); ctx.closePath();
            ctx.stroke();
            break;

        case "leaf":
            ctx.beginPath();
            ctx.moveTo(13.2, 2.8);
            ctx.quadraticCurveTo(4.5, 2.8, 3.6, 10.2);
            ctx.quadraticCurveTo(3.4, 12.6, 5.8, 12.4);
            ctx.quadraticCurveTo(13.2, 11.5, 13.2, 2.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(3.0, 13.0);
            ctx.quadraticCurveTo(7.2, 8.8, 11.2, 4.8);
            ctx.stroke();
            break;

        case "restart":
            ctx.beginPath();
            ctx.arc(8, 8, 5.0, -Math.PI * 0.25, Math.PI * 1.45, false);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(11.2, 2.6);
            ctx.lineTo(12.2, 5.4);
            ctx.lineTo(9.4, 5.2);
            ctx.stroke();
            break;

        case "sleep":
            ctx.beginPath();
            // Bottom-left large Z
            ctx.moveTo(2.8, 9.4); ctx.lineTo(7.4, 9.4); ctx.lineTo(2.8, 13.8); ctx.lineTo(7.4, 13.8);
            // Middle medium Z
            ctx.moveTo(7.4, 5.4); ctx.lineTo(11.0, 5.4); ctx.lineTo(7.4, 8.8); ctx.lineTo(11.0, 8.8);
            // Top-right small Z
            ctx.moveTo(10.6, 2.2); ctx.lineTo(13.4, 2.2); ctx.lineTo(10.6, 4.8); ctx.lineTo(13.4, 4.8);
            ctx.stroke();
            break;

        case "hibernate":
            ctx.beginPath();
            for (var k = 0; k < 6; k++) {
                var ang = (k * Math.PI) / 3.0 - Math.PI / 2.0;
                var tx = 8 + 5.8 * Math.cos(ang);
                var ty = 8 + 5.8 * Math.sin(ang);
                ctx.moveTo(8, 8);
                ctx.lineTo(tx, ty);
                var bx = 8 + 3.6 * Math.cos(ang);
                var by = 8 + 3.6 * Math.sin(ang);
                ctx.moveTo(bx, by);
                ctx.lineTo(8 + 5.0 * Math.cos(ang - 0.42), 8 + 5.0 * Math.sin(ang - 0.42));
                ctx.moveTo(bx, by);
                ctx.lineTo(8 + 5.0 * Math.cos(ang + 0.42), 8 + 5.0 * Math.sin(ang + 0.42));
            }
            ctx.stroke();
            break;

        case "lock":
            ctx.beginPath();
            ctx.roundedRect(3.5, 7.2, 9.0, 6.2, 1.5, 1.5);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 6.5, 2.7, Math.PI, 0, false);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8, 10.3, 0.9, 0, Math.PI * 2);
            ctx.fill();
            break;

        case "logout":
            ctx.beginPath();
            ctx.moveTo(9.0, 2.8); ctx.lineTo(4.0, 2.8);
            ctx.lineTo(4.0, 13.2); ctx.lineTo(9.0, 13.2);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(7.2, 8.0); ctx.lineTo(13.0, 8.0);
            ctx.moveTo(10.8, 5.6); ctx.lineTo(13.2, 8.0); ctx.lineTo(10.8, 10.4);
            ctx.stroke();
            break;

        case "headphones":
            ctx.beginPath();
            ctx.arc(8, 8.2, 5.2, Math.PI, 0, false);
            ctx.stroke();
            ctx.beginPath();
            ctx.roundedRect(2.2, 8.0, 2.6, 5.0, 1.2, 1.2);
            ctx.roundedRect(11.2, 8.0, 2.6, 5.0, 1.2, 1.2);
            ctx.stroke();
            break;

        case "bolt":
            ctx.beginPath();
            ctx.moveTo(0.8, 9.8);
            ctx.lineTo(9.2, 2.2);
            ctx.lineTo(9.2, 7.6);
            ctx.lineTo(15.2, 6.2);
            ctx.lineTo(6.8, 13.8);
            ctx.lineTo(6.8, 8.4);
            ctx.closePath();
            ctx.fill();
            break;

        case "terminal":
            ctx.beginPath();
            ctx.roundedRect(2.0, 3.0, 12.0, 10.0, 1.8, 1.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(4.6, 6.2); ctx.lineTo(7.2, 8.0); ctx.lineTo(4.6, 9.8);
            ctx.moveTo(8.4, 9.8); ctx.lineTo(11.4, 9.8);
            ctx.stroke();
            break;

        case "dashboard":
            ctx.beginPath();
            ctx.roundedRect(2.2, 2.2, 5.0, 6.4, 1.3, 1.3);
            ctx.roundedRect(2.2, 10.2, 5.0, 3.6, 1.3, 1.3);
            ctx.roundedRect(8.8, 2.2, 5.0, 3.6, 1.3, 1.3);
            ctx.roundedRect(8.8, 7.4, 5.0, 6.4, 1.3, 1.3);
            ctx.stroke();
            break;

        case "user":
            ctx.beginPath();
            ctx.arc(8.0, 5.2, 2.6, 0, Math.PI * 2);
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(8.0, 14.4, 5.0, Math.PI * 1.12, Math.PI * 1.88);
            ctx.stroke();
            break;

        case "tools":
            // Symmetric toolbox with top handle, lid seam, and center clasp
            ctx.beginPath();
            ctx.moveTo(5.8, 5.0);
            ctx.lineTo(5.8, 3.2);
            ctx.lineTo(10.2, 3.2);
            ctx.lineTo(10.2, 5.0);
            ctx.stroke();
            ctx.beginPath();
            ctx.roundedRect(2.4, 5.0, 11.2, 8.2, 1.8, 1.8);
            ctx.stroke();
            ctx.beginPath();
            ctx.moveTo(2.4, 8.2);
            ctx.lineTo(13.6, 8.2);
            ctx.moveTo(8.0, 7.3);
            ctx.lineTo(8.0, 9.3);
            ctx.stroke();
            break;
        }
    }
}
