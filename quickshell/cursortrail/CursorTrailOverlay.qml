pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: overlayRoot

    property var modelData: null
    screen: modelData

    visible: CursorTrailDaemon.enabled
    color: "transparent"
    focusable: false
    exclusiveZone: 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.namespace: "quickshell-cursor-trail"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Empty input region makes the full-screen overlay 100% click-through
    mask: Region {}

    property var _particles: []
    property bool _hasParticles: false
    property real _lastX: -1
    property real _lastY: -1
    property string _spriteUrl: ""
    property string _loadedUrl: ""

    // Previous frame bounding box so we only clear the active trail region
    property bool _hasDirty: false
    property real _dirtyX: 0
    property real _dirtyY: 0
    property real _dirtyW: 0
    property real _dirtyH: 0

    onVisibleChanged: {
        if (!visible) {
            _particles = [];
            _hasParticles = false;
            _lastX = -1;
            _lastY = -1;
        } else if (_hasDirty) {
            trailCanvas.requestPaint();
        }
    }

    Connections {
        target: CursorTrailDaemon

        function onTrailColorChanged() {
            spriteCanvas.requestPaint();
        }

        function onCursorSampled(gx, gy) {
            if (!CursorTrailDaemon.enabled || overlayRoot.width <= 0 || overlayRoot.height <= 0) return;

            const scr = overlayRoot.modelData || overlayRoot.screen;
            const sx = scr ? scr.x : 0;
            const sy = scr ? scr.y : 0;
            const lx = gx - sx;
            const ly = gy - sy;
            const margin = CursorTrailDaemon.spriteSize;

            if (lx < -margin || lx > overlayRoot.width + margin || ly < -margin || ly > overlayRoot.height + margin) {
                overlayRoot._lastX = -1;
                overlayRoot._lastY = -1;
                return;
            }

            const now = Date.now();
            const list = overlayRoot._particles;

            if (overlayRoot._lastX < 0 || overlayRoot._lastY < 0) {
                list.push({ x: lx, y: ly, t: now });
            } else {
                const dx = lx - overlayRoot._lastX;
                const dy = ly - overlayRoot._lastY;
                const dist = Math.sqrt(dx * dx + dy * dy);

                if (dist > 360) {
                    // Cursor warped or jumped between screens — don't streak across the screen
                    list.push({ x: lx, y: ly, t: now });
                } else if (dist >= 0.5) {
                    const step = Math.max(1.5, CursorTrailDaemon.spacing);
                    const steps = Math.min(48, Math.max(1, Math.floor(dist / step)));
                    for (let i = 1; i <= steps; i++) {
                        const frac = i / steps;
                        list.push({
                            x: overlayRoot._lastX + dx * frac,
                            y: overlayRoot._lastY + dy * frac,
                            t: now - (1.0 - frac) * 28
                        });
                    }
                }
            }

            overlayRoot._lastX = lx;
            overlayRoot._lastY = ly;

            const cap = CursorTrailDaemon.maxParticles;
            if (list.length > cap) {
                list.splice(0, list.length - cap);
            }

            if (list.length > 0 && !overlayRoot._hasParticles) {
                overlayRoot._hasParticles = true;
            }
        }
    }

    Component.onCompleted: {
        spriteCanvas.requestPaint();
    }

    // Clipped 0x0 container keeps spriteCanvas visible so onPaint generates the 64x64 texture once
    Item {
        width: 0
        height: 0
        clip: true

        Canvas {
            id: spriteCanvas
            width: 64
            height: 64
            renderTarget: Canvas.Image

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.clearRect(0, 0, width, height);

                const c = CursorTrailDaemon.trailColor;
                const r = Math.round(c.r * 255);
                const g = Math.round(c.g * 255);
                const b = Math.round(c.b * 255);
                const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;

                const cx = width * 0.5;
                const cy = height * 0.5;
                const grad = ctx.createRadialGradient(cx, cy, 0, cx, cy, cx);
                if (lum < 0.15) {
                    grad.addColorStop(0.00, "rgba(" + r + ", " + g + ", " + b + ", 1.0)");
                    grad.addColorStop(0.55, "rgba(" + r + ", " + g + ", " + b + ", 0.85)");
                    grad.addColorStop(0.85, "rgba(" + r + ", " + g + ", " + b + ", 0.35)");
                    grad.addColorStop(1.00, "rgba(" + r + ", " + g + ", " + b + ", 0.0)");
                } else {
                    grad.addColorStop(0.00, "rgba(255, 255, 255, 0.95)");
                    grad.addColorStop(0.20, "rgba(" + r + ", " + g + ", " + b + ", 0.85)");
                    grad.addColorStop(0.55, "rgba(" + r + ", " + g + ", " + b + ", 0.28)");
                    grad.addColorStop(1.00, "rgba(" + r + ", " + g + ", " + b + ", 0.0)");
                }

                ctx.fillStyle = grad;
                ctx.fillRect(0, 0, width, height);

                const url = spriteCanvas.toDataURL("image/png");
                if (url && url !== overlayRoot._spriteUrl) {
                    if (overlayRoot._spriteUrl.length > 0) {
                        trailCanvas.unloadImage(overlayRoot._spriteUrl);
                    }
                    overlayRoot._spriteUrl = url;
                    trailCanvas.loadImage(url);
                }
            }
        }
    }

    // Single vsync driver — no duplicate requestPaint() calls from onCursorSampled
    FrameAnimation {
        id: animLoop
        running: overlayRoot._hasParticles && CursorTrailDaemon.enabled
        onTriggered: trailCanvas.requestPaint()
    }

    Canvas {
        id: trailCanvas
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject

        onImageLoaded: {
            if (overlayRoot._spriteUrl && isImageLoaded(overlayRoot._spriteUrl)) {
                overlayRoot._loadedUrl = overlayRoot._spriteUrl;
            }
        }

        onPaint: {
            const ctx = getContext("2d");

            if (overlayRoot._hasDirty) {
                ctx.clearRect(overlayRoot._dirtyX, overlayRoot._dirtyY, overlayRoot._dirtyW, overlayRoot._dirtyH);
                overlayRoot._hasDirty = false;
            }

            if (!CursorTrailDaemon.enabled) return;

            const list = overlayRoot._particles;
            if (list.length === 0) {
                overlayRoot._hasParticles = false;
                return;
            }

            const now = Date.now();
            const fadeMs = Math.max(40, CursorTrailDaemon.fadeMs);
            const baseSize = CursorTrailDaemon.spriteSize;
            const maxAlpha = CursorTrailDaemon.trailOpacity;

            let writeIdx = 0;
            for (let i = 0; i < list.length; i++) {
                if ((now - list[i].t) < fadeMs) {
                    list[writeIdx++] = list[i];
                }
            }
            list.length = writeIdx;

            if (list.length === 0) {
                overlayRoot._hasParticles = false;
                return;
            }

            const sprite = overlayRoot._loadedUrl;
            const useSprite = sprite.length > 0 && isImageLoaded(sprite);
            const fallbackColor = CursorTrailDaemon.trailColor.toString();

            const c = CursorTrailDaemon.trailColor;
            const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
            const isDarkTrail = lum < 0.15;

            let minX = 1e9;
            let minY = 1e9;
            let maxX = -1e9;
            let maxY = -1e9;

            ctx.save();
            ctx.globalCompositeOperation = isDarkTrail ? "source-over" : "lighter";

            for (let j = 0; j < list.length; j++) {
                const p = list[j];
                const age = now - p.t;
                const life = Math.max(0.0, Math.min(1.0, 1.0 - (age / fadeMs)));
                const alpha = life * life * maxAlpha;
                if (alpha <= 0.004) continue;

                const size = baseSize * (0.35 + 0.65 * life);
                const half = size * 0.5;
                const x0 = p.x - half;
                const y0 = p.y - half;

                if (x0 < minX) minX = x0;
                if (y0 < minY) minY = y0;
                if (x0 + size > maxX) maxX = x0 + size;
                if (y0 + size > maxY) maxY = y0 + size;

                ctx.globalAlpha = alpha;
                if (useSprite) {
                    ctx.drawImage(sprite, x0, y0, size, size);
                } else {
                    ctx.fillStyle = fallbackColor;
                    ctx.beginPath();
                    ctx.arc(p.x, p.y, half, 0, Math.PI * 2);
                    ctx.fill();
                }
            }

            ctx.restore();

            if (maxX > minX && maxY > minY) {
                const pad = 4;
                overlayRoot._dirtyX = Math.max(0, Math.floor(minX - pad));
                overlayRoot._dirtyY = Math.max(0, Math.floor(minY - pad));
                overlayRoot._dirtyW = Math.min(width - overlayRoot._dirtyX, Math.ceil(maxX - minX + pad * 2));
                overlayRoot._dirtyH = Math.min(height - overlayRoot._dirtyY, Math.ceil(maxY - minY + pad * 2));
                overlayRoot._hasDirty = true;
            }
        }
    }
}
