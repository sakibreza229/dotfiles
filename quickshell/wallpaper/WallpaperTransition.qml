import QtQuick
import "../daemon/wallpaper"

Item {
    id: root

    property string source: ""
    property ShaderEffectSource currentCapture: capture1
    property real transitionProgress: 1
    property int duration: 900
    property size imageSourceSize: Qt.size(0, 0)
    property int activeMode: 0
    property int _lastRandomMode: -1
    property real originX: 0.5
    property real originY: 0.5

    function pickTransitionParams() {
        var modeName = WallpaperDaemon.transitionMode || "random";
        var map = { "grow": 2, "outer": 3 };
        if (modeName === "random") {
            // Pure random: 70% grow, 30% outer
            activeMode = (Math.random() < 0.70) ? 2 : 3;
        } else {
            activeMode = (map[modeName] !== undefined) ? map[modeName] : 2;
        }
        originX = 0.1 + Math.random() * 0.8;
        originY = 0.1 + Math.random() * 0.8;
    }

    onSourceChanged: {
        if (!source || source.length === 0) return;

        if (live.source.toString().length === 0) {
            live.source = source;
            return;
        }

        pickTransitionParams();
        transitionAnim.stop();

        if (transitionProgress < 1) {
            currentCapture = currentCapture === capture1 ? capture2 : capture1;
            currentCapture.sourceItem = transition;
        } else {
            currentCapture.sourceItem = live;
        }

        currentCapture.visible = true;
        currentCapture.scheduleUpdate();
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
        easing.type: Easing.InOutCubic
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
            live.source = root.source;
            if (live.status === Image.Ready) {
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
            live.source = root.source;
            if (live.status === Image.Ready) {
                transitionAnim.start();
            }
        }
    }

    Image {
        id: live
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: root.imageSourceSize
        layer.enabled: true

        onStatusChanged: {
            if (status === Image.Ready && source.toString() === root.source && root.transitionProgress < 1) {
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
