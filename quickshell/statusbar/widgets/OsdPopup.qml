import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"
import "../../daemon/system"

PanelWindow {
    id: osdRoot

    property bool isOpen: false
    property string osdKind: "volume" // "volume" | "brightness"
    property int displayValue: 0
    property bool isMuted: false
    property bool _ready: false

    anchors {
        bottom: true
    }
    margins {
        bottom: 64
    }
    implicitWidth: 256
    implicitHeight: 52
    color: "transparent"
    exclusiveZone: 0
    focusable: false
    visible: isOpen || pill.opacity > 0.01

    Timer {
        id: startupGuard
        interval: 1500
        running: true
        repeat: false
        onTriggered: osdRoot._ready = true
    }

    Timer {
        id: hideTimer
        interval: 1600
        repeat: false
        onTriggered: osdRoot.isOpen = false
    }

    function showVolume() {
        if (!_ready) return;
        osdKind = "volume";
        displayValue = VolumeDaemon.volume;
        isMuted = VolumeDaemon.muted;
        isOpen = true;
        hideTimer.restart();
    }

    function showBrightness() {
        if (!_ready) return;
        osdKind = "brightness";
        displayValue = BrightnessDaemon.brightness;
        isMuted = false;
        isOpen = true;
        hideTimer.restart();
    }

    Connections {
        target: VolumeDaemon
        function onVolumeChanged() { osdRoot.showVolume(); }
        function onMutedChanged()  { osdRoot.showVolume(); }
    }

    Connections {
        target: BrightnessDaemon
        function onBrightnessChanged() { osdRoot.showBrightness(); }
    }

    readonly property string osdIcon: {
        if (osdKind === "brightness") {
            if (displayValue < 35) return "󰃞";
            if (displayValue < 70) return "󰃟";
            return "󰃠";
        }
        if (isMuted || displayValue === 0) return "󰖁";
        if (displayValue < 35) return "󰕿";
        if (displayValue < 70) return "󰖀";
        return "󰕾";
    }

    readonly property color barColor: {
        if (osdKind === "volume" && isMuted) return ThemeDaemon.accentRed;
        if (osdKind === "brightness") return ThemeDaemon.accentYellow;
        return ThemeDaemon.accent;
    }

    Rectangle {
        id: pill
        anchors.fill: parent
        anchors.margins: 2
        radius: 14
        color: ThemeDaemon.bgElevated
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: osdRoot.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: osdRoot.isOpen ? 0 : 14
            Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 14
                rightMargin: 14
            }
            spacing: 10

            Text {
                text: osdRoot.osdIcon
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 16
                color: osdRoot.barColor
                Layout.preferredWidth: 20
                horizontalAlignment: Text.AlignHCenter
            }

            // Progress track
            Rectangle {
                Layout.fillWidth: true
                height: 6
                radius: 3
                color: ThemeDaemon.bgTrack

                Rectangle {
                    height: parent.height
                    radius: 3
                    width: (osdRoot.osdKind === "volume" && osdRoot.isMuted)
                        ? 0
                        : Math.max(0, Math.min(parent.width, parent.width * (osdRoot.displayValue / 100.0)))
                    color: osdRoot.barColor

                    Behavior on width { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
            }

            Text {
                text: (osdRoot.osdKind === "volume" && osdRoot.isMuted) ? "Mute" : (osdRoot.displayValue + "%")
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: (osdRoot.osdKind === "volume" && osdRoot.isMuted) ? ThemeDaemon.accentRed : ThemeDaemon.textPrimary
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
