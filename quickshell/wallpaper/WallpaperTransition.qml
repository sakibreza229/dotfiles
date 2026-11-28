import QtQuick

Item {
    id: root

    property string source: ""
    property ShaderEffectSource currentCapture: capture1
    property real transitionProgress: 1
    property int duration: 650
    property size imageSourceSize: Qt.size(0, 0)

    onSourceChanged: {
        if (!source || source.length === 0) return;

        if (live.source.toString().length === 0) {
            live.source = source;
            return;
        }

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

        anchors.fill: parent
        visible: root.transitionProgress < 1
        fragmentShader: Qt.resolvedUrl("shaders/wipe.frag.qsb")
    }
}
