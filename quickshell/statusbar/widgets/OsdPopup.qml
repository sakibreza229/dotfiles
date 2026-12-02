import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../daemon/theme"
import "../../daemon/system"

PanelWindow {
    id: osdRoot

    property bool isOpen: false
    property string lastChanged: "volume" // "volume" | "brightness"
    property bool _ready: false

    anchors {
        right: true
    }
    margins {
        right: (ThemeDaemon.notificationPanelOpen ? ThemeDaemon.notificationPanelWidth : 0)
             + (ThemeDaemon.powerPanelOpen ? ThemeDaemon.powerPanelWidth : 0)
    }
    implicitWidth: dockWrap.bodyWidth
    implicitHeight: dockWrap.bodyHeight + dockWrap.earSize * 2
    color: "transparent"
    exclusiveZone: 0
    focusable: false
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    visible: isOpen || dockWrap.opacity > 0.01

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
        lastChanged = "volume";
        isOpen = true;
        hideTimer.restart();
    }

    function showBrightness() {
        if (!_ready) return;
        lastChanged = "brightness";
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

    readonly property string volumeIcon: {
        if (VolumeDaemon.muted || VolumeDaemon.volume === 0) return "󰖁";
        if (VolumeDaemon.volume < 35) return "󰕿";
        if (VolumeDaemon.volume < 70) return "󰖀";
        return "󰕾";
    }

    readonly property string brightnessIcon: {
        if (BrightnessDaemon.brightness < 35) return "󰃞";
        if (BrightnessDaemon.brightness < 70) return "󰃟";
        return "󰃠";
    }

    readonly property color volColor: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.accent

    Item {
        id: dockWrap

        readonly property int earSize: 28
        readonly property int cornerRadius: 20
        readonly property int bodyWidth: 64
        readonly property int bodyHeight: contentCol.implicitHeight + 28

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: bodyWidth
        height: bodyHeight + earSize * 2

        opacity: osdRoot.isOpen ? 1.0 : 0.0
        transform: Translate {
            x: osdRoot.isOpen ? 0 : 110
            Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Concave-ear dock silhouette matching PowerPanel & NotificationPanel
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillColor: ThemeDaemon.bgBase

                startX: dockWrap.bodyWidth
                startY: 0

                // Top-right concave flare into screen edge or NotificationPanel left edge
                PathQuad {
                    x: dockWrap.bodyWidth - dockWrap.earSize
                    y: dockWrap.earSize
                    controlX: dockWrap.bodyWidth
                    controlY: dockWrap.earSize
                }
                // Top edge
                PathLine {
                    x: dockWrap.cornerRadius
                    y: dockWrap.earSize
                }
                // Top-left convex corner
                PathQuad {
                    x: 0
                    y: dockWrap.earSize + dockWrap.cornerRadius
                    controlX: 0
                    controlY: dockWrap.earSize
                }
                // Left edge
                PathLine {
                    x: 0
                    y: dockWrap.earSize + dockWrap.bodyHeight - dockWrap.cornerRadius
                }
                // Bottom-left convex corner
                PathQuad {
                    x: dockWrap.cornerRadius
                    y: dockWrap.earSize + dockWrap.bodyHeight
                    controlX: 0
                    controlY: dockWrap.earSize + dockWrap.bodyHeight
                }
                // Bottom edge
                PathLine {
                    x: dockWrap.bodyWidth - dockWrap.earSize
                    y: dockWrap.earSize + dockWrap.bodyHeight
                }
                // Bottom-right concave flare into screen edge or NotificationPanel left edge
                PathQuad {
                    x: dockWrap.bodyWidth
                    y: dockWrap.earSize * 2 + dockWrap.bodyHeight
                    controlX: dockWrap.bodyWidth
                    controlY: dockWrap.earSize + dockWrap.bodyHeight
                }
                // Close along right edge
                PathLine {
                    x: dockWrap.bodyWidth
                    y: 0
                }
            }
        }

        ColumnLayout {
            id: contentCol
            anchors.centerIn: parent
            spacing: 12

            // Top: Volume
            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6
                opacity: osdRoot.lastChanged === "volume" ? 1.0 : 0.78
                Behavior on opacity { NumberAnimation { duration: 150 } }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: osdRoot.volumeIcon
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    color: osdRoot.volColor
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 8
                    Layout.preferredHeight: 88
                    radius: 4
                    color: ThemeDaemon.bgTrack

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        radius: 4
                        height: VolumeDaemon.muted
                            ? 0
                            : Math.max(0, Math.min(parent.height, parent.height * (VolumeDaemon.volume / 100.0)))
                        color: osdRoot.volColor

                        Behavior on height { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 32
                    horizontalAlignment: Text.AlignHCenter
                    text: VolumeDaemon.muted ? "Mute" : (VolumeDaemon.volume + "%")
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: VolumeDaemon.muted ? ThemeDaemon.accentRed : ThemeDaemon.textPrimary
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 28
                height: 1
                color: ThemeDaemon.borderSoft
            }

            // Bottom: Brightness
            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6
                opacity: osdRoot.lastChanged === "brightness" ? 1.0 : 0.78
                Behavior on opacity { NumberAnimation { duration: 150 } }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: osdRoot.brightnessIcon
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    color: ThemeDaemon.accentYellow
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 8
                    Layout.preferredHeight: 88
                    radius: 4
                    color: ThemeDaemon.bgTrack

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        radius: 4
                        height: Math.max(0, Math.min(parent.height, parent.height * (BrightnessDaemon.brightness / 100.0)))
                        color: ThemeDaemon.accentYellow

                        Behavior on height { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 32
                    horizontalAlignment: Text.AlignHCenter
                    text: BrightnessDaemon.brightness + "%"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: ThemeDaemon.textPrimary
                }
            }
        }
    }
}
