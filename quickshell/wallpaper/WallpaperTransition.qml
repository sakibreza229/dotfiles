import QtQuick
import "../daemon/wallpaper"

Item {
    id: root

    property string source: ""
    property string _pendingSource: ""
    property ShaderEffectSource currentCapture: capture1
    property real transitionProgress: 1
    property int duration: 900
    property size imageSourceSize: Qt.size(0, 0)
    property int activeMode: 0
    property int _lastRandomMode: -1
    property real originX: 0.5
    property real originY: 0.5
    property bool _transitionLocked: false

    // Debounce timer — absorbs rapid switches, only applies the latest source
    Timer {
        id: debounce
        interval: 25
        repeat: false
        onTriggered: {
            if (!root._pendingSource || root._pendingSource.length === 0) return;
            if (preloadImg.source.toString() === root._pendingSource && preloadImg.status === Image.Ready) {
                root._applySource(root._pendingSource);
            } else {
                preloadImg.source = root._pendingSource;
            }
        }
    }

    // Pre-decode incoming 1080p texture asynchronously before starting the shader
    // so frame 1 of the animation has zero JPEG decode / upload stutter
    Image {
        id: preloadImg
        visible: false
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: (root.imageSourceSize.width > 0 && root.imageSourceSize.height > 0)
            ? root.imageSourceSize
            : Qt.size(Math.max(1, root.width), Math.max(1, root.height))

        onStatusChanged: {
            if (status === Image.Ready && source.toString() === root._pendingSource) {
                root._applySource(root._pendingSource);
            }
        }
    }

    function pickTransitionParams() {
        var modeName = WallpaperDaemon.transitionMode || "random";
        var map = { "grow": 2, "outer": 3 };
        if (modeName === "random") {
            activeMode = (Math.random() < 0.70) ? 2 : 3;
        } else {
            activeMode = (map[modeName] !== undefined) ? map[modeName] : 2;
        }

        // Truly random anywhere on screen, just avoiding landing near the previous origin
        var nx = 0.5;
        var ny = 0.5;
        for (var attempt = 0; attempt < 12; attempt++) {
            nx = 0.04 + Math.random() * 0.92;
            ny = 0.04 + Math.random() * 0.92;
            var dx = nx - originX;
            var dy = ny - originY;
            if (Math.sqrt(dx * dx + dy * dy) >= 0.42) break;
        }
        originX = nx;
        originY = ny;
    }

    function _applySource(src) {
        if (!src || src.length === 0) return;

        // First wallpaper — just load it, no transition needed
        if (live.source.toString().length === 0) {
            live.source = src;
            return;
        }

        // Guard: if a transition just started (< 25% done), let it settle first
        // by queueing this apply after the animation ticks forward a bit
        if (_transitionLocked) {
            _pendingSource = src;
            debounce.restart();
            return;
        }

        pickTransitionParams();
        transitionAnim.stop();

        if (transitionProgress < 1) {
            // Mid-transition: snapshot the current blend as the new "from" frame
            currentCapture = currentCapture === capture1 ? capture2 : capture1;
            currentCapture.sourceItem = transition;
        } else {
            currentCapture.sourceItem = live;
        }

        _transitionLocked = true;
        currentCapture.visible = true;
        currentCapture.scheduleUpdate();
    }

    onSourceChanged: {
        if (!source || source.length === 0) return;
        _pendingSource = source;
        debounce.restart();
    }

    Component.onCompleted: {
        if (source && source.length > 0) {
            live.source = source;
        }
    }

    NumberAnimation on transitionProgress {
        id: transitionAnim
        running: false
        duration: root.duration
        easing.type: Easing.OutCubic
        to: 1
    }

    ShaderEffectSource {
        id: capture1
        anchors.fill: parent
        live: false
        visible: false

        onScheduledUpdateCompleted: {
            visible = false;
            transition.from = this;
            root.transitionProgress = 0;
            root._transitionLocked = false;
            live.source = root._pendingSource;
            if (live.status === Image.Ready && live.source.toString() === root._pendingSource) {
                transitionAnim.start();
            }
        }
    }

    ShaderEffectSource {
        id: capture2
        anchors.fill: parent
        live: false
        visible: false

        onScheduledUpdateCompleted: {
            visible = false;
            transition.from = this;
            root.transitionProgress = 0;
            root._transitionLocked = false;
            live.source = root._pendingSource;
            if (live.status === Image.Ready && live.source.toString() === root._pendingSource) {
                transitionAnim.start();
            }
        }
    }

    Image {
        id: live
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: (root.imageSourceSize.width > 0 && root.imageSourceSize.height > 0)
            ? root.imageSourceSize
            : Qt.size(Math.max(1, root.width), Math.max(1, root.height))
        layer.enabled: root.transitionProgress < 1 || capture1.visible || capture2.visible

        onStatusChanged: {
            if (status === Image.Ready && source.toString() === root._pendingSource && root.transitionProgress < 1) {
                transitionAnim.start();
            }
        }
    }

    ShaderEffect {
        id: transition
        property Item from
        property Item to: live
        property real progress: root.transitionProgress
        property real aspect: width / Math.max(1, height)
        property real mode: root.activeMode
        property real originX: root.originX
        property real originY: root.originY

        anchors.fill: parent
        visible: root.transitionProgress < 1
        fragmentShader: Qt.resolvedUrl("shaders/transition.frag.qsb")
    }
}
