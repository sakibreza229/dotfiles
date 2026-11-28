import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: systemControlsWidget

    property int audioVolume: 25
    property bool audioMuted: false
    property int brightnessVal: 50
    property int maxBrightness: 96000
    property string backlightDevice: "intel_backlight"
    property int batteryPct: 100
    property string batteryStatus: "Unknown"
    property string powerProfile: "balanced"
    readonly property bool batteryHovered: batteryHover.hovered

    // Color strictly follows charge level: green (>50%), yellow (21-50%), red (<=20%)
    readonly property color batteryAccent: batteryPct > 50
        ? "#a6e3a1"
        : (batteryPct <= 20 ? "#f38ba8" : "#f9e2af")

    function setPowerProfile(profileId) {
        powerProfile = profileId;
        Quickshell.execDetached(["powerprofilesctl", "set", profileId]);
    }

    function setAudioVolume(pct) {
        pct = Math.max(0, Math.min(100, Math.round(pct)));
        audioVolume = pct;
        audioMuted = false;
        var fraction = (pct / 100).toFixed(2);
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", fraction]);
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
    }

    function toggleAudioMute() {
        audioMuted = !audioMuted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function stepAudioVolume(delta) {
        setAudioVolume(audioVolume + delta);
    }

    function setBrightness(pct) {
        pct = Math.max(1, Math.min(100, Math.round(pct)));
        brightnessVal = pct;
        var raw = Math.round((pct / 100) * maxBrightness);
        Quickshell.execDetached([
            "busctl", "call", "org.freedesktop.login1",
            "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session", "SetBrightness",
            "ssu", "backlight", backlightDevice, String(raw)
        ]);
    }

    function stepBrightness(delta) {
        setBrightness(brightnessVal + delta);
    }

    Process {
        id: getMaxBrightnessProc
        command: ["cat", "/sys/class/backlight/" + systemControlsWidget.backlightDevice + "/max_brightness"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim());
                if (!isNaN(v) && v > 0) systemControlsWidget.maxBrightness = v;
            }
        }
    }

    Process {
        id: getBrightnessProc
        command: ["cat", "/sys/class/backlight/" + systemControlsWidget.backlightDevice + "/brightness"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var v = parseInt(data.trim());
                if (!isNaN(v)) systemControlsWidget.brightnessVal = Math.round((v / systemControlsWidget.maxBrightness) * 100);
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            if (!getBrightnessProc.running) {
                getBrightnessProc.running = true;
            }
        }
    }

    Process {
        id: getVolumeProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var str = data.trim();
                systemControlsWidget.audioMuted = str.indexOf("[MUTED]") !== -1;
                var m = str.match(/Volume:\s+([0-9.]+)/);
                if (m) systemControlsWidget.audioVolume = Math.round(parseFloat(m[1]) * 100);
            }
        }
    }

    Process {
        id: volumeWatcher
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("sink") !== -1 || line.indexOf("server") !== -1) {
                    if (!getVolumeProc.running) {
                        getVolumeProc.running = true;
                    }
                }
            }
        }
    }

    Process {
        id: getBatteryProc
        command: ["sh", "-c", "printf '%s|%s\\n' \"$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)\" \"$(cat /sys/class/power_supply/BAT0/status 2>/dev/null)\""]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                var pct = parseInt(parts[0]);
                if (!isNaN(pct)) systemControlsWidget.batteryPct = Math.max(0, Math.min(100, pct));
                if (parts[1]) systemControlsWidget.batteryStatus = parts[1].trim();
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getBatteryProc.running) {
                getBatteryProc.running = true;
            }
            if (!getProfileProc.running) {
                getProfileProc.running = true;
            }
        }
    }

    Process {
        id: getProfileProc
        command: ["sh", "-c", "powerprofilesctl get 2>/dev/null || echo balanced"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var p = data.trim();
                if (p.length > 0) systemControlsWidget.powerProfile = p;
            }
        }
    }

    height: 28
    width: sysRow.implicitWidth + 14
    radius: 6
    color: "#4d1e1e2e"

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Row {
        id: sysRow
        anchors.centerIn: parent
        spacing: 8

        // Brightness Controller (slider reveals on hover)
        Item {
            id: brightSection
            height: 28
            width: brightRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            HoverHandler {
                id: brightHover
            }

            Row {
                id: brightRow
                anchors.centerIn: parent
                spacing: 6

                VectorIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "sun"
                    color: "#f9e2af"
                    size: 14
                }

                Rectangle {
                    id: brightTrack
                    readonly property bool expanded: brightHover.hovered || brightSliderMouse.pressed
                    width: expanded ? 50 : 0
                    height: 5
                    radius: 3
                    color: "#313244"
                    clip: true
                    visible: width > 0
                    opacity: expanded ? 1 : 0
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: Math.max(0, Math.min(parent.width, (parent.width * systemControlsWidget.brightnessVal / 100)))
                        color: "#f9e2af"

                        Behavior on width {
                            enabled: !brightSliderMouse.pressed
                            NumberAnimation { duration: 100 }
                        }
                    }

                    MouseArea {
                        id: brightSliderMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true

                        function updateFromMouse(mouse) {
                            var xPos = Math.max(0, Math.min(brightTrack.width, mouse.x));
                            var pct = Math.round((xPos / brightTrack.width) * 100);
                            systemControlsWidget.setBrightness(pct);
                        }

                        onPressed: mouse => updateFromMouse(mouse)
                        onPositionChanged: mouse => {
                            if (pressed) updateFromMouse(mouse);
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: systemControlsWidget.brightnessVal + "%"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.AllPointerTypes
                onWheel: event => {
                    var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                    if (dy > 0) systemControlsWidget.stepBrightness(5);
                    else if (dy < 0) systemControlsWidget.stepBrightness(-5);
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

        // Volume Controller (slider reveals on hover)
        Item {
            id: volSection
            height: 28
            width: volRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            HoverHandler {
                id: volHover
            }

            Row {
                id: volRow
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    width: 18
                    height: 18
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: muteBtnMouse.containsMouse ? "#313244" : "transparent"

                    Behavior on color { ColorAnimation { duration: 100 } }

                    VectorIcon {
                        anchors.centerIn: parent
                        name: systemControlsWidget.audioMuted ? "volume-muted" : "volume"
                        level: systemControlsWidget.audioVolume > 50 ? 2 : (systemControlsWidget.audioVolume > 0 ? 1 : 0)
                        color: systemControlsWidget.audioMuted ? "#f38ba8" : "#89b4fa"
                        size: 14
                    }

                    MouseArea {
                        id: muteBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: systemControlsWidget.toggleAudioMute()
                    }
                }

                Rectangle {
                    id: volTrack
                    readonly property bool expanded: volHover.hovered || volSliderMouse.pressed
                    width: expanded ? 50 : 0
                    height: 5
                    radius: 3
                    color: "#313244"
                    clip: true
                    visible: width > 0
                    opacity: expanded ? 1 : 0
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: Math.max(0, Math.min(parent.width, (parent.width * (systemControlsWidget.audioMuted ? 0 : systemControlsWidget.audioVolume) / 100)))
                        color: systemControlsWidget.audioMuted ? "#585b70" : "#89b4fa"

                        Behavior on width {
                            enabled: !volSliderMouse.pressed
                            NumberAnimation { duration: 100 }
                        }
                    }

                    MouseArea {
                        id: volSliderMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true

                        function updateFromMouse(mouse) {
                            var xPos = Math.max(0, Math.min(volTrack.width, mouse.x));
                            var pct = Math.round((xPos / volTrack.width) * 100);
                            systemControlsWidget.setAudioVolume(pct);
                        }

                        onPressed: mouse => updateFromMouse(mouse)
                        onPositionChanged: mouse => {
                            if (pressed) updateFromMouse(mouse);
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: systemControlsWidget.audioMuted ? "MUTE" : (systemControlsWidget.audioVolume + "%")
                    color: systemControlsWidget.audioMuted ? "#f38ba8" : "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.AllPointerTypes
                onWheel: event => {
                    var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
                    if (dy > 0) systemControlsWidget.stepAudioVolume(5);
                    else if (dy < 0) systemControlsWidget.stepAudioVolume(-5);
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#45475a"
            font.pixelSize: 9
        }

        // Battery Percentage Indicator
        Item {
            id: batterySection
            height: 20
            width: batteryRow.implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            HoverHandler {
                id: batteryHover
            }

            Row {
                id: batteryRow
                anchors.centerIn: parent
                spacing: 5

                // Profile-specific icon: battery (balanced/charging), leaf (power-saver), flame (performance)
                VectorIcon {
                    visible: systemControlsWidget.batteryStatus !== "Charging"
                        && (systemControlsWidget.powerProfile === "performance" || systemControlsWidget.powerProfile === "power-saver")
                    anchors.verticalCenter: parent.verticalCenter
                    name: systemControlsWidget.powerProfile === "performance" ? "flame" : "leaf"
                    color: systemControlsWidget.batteryAccent
                    size: 14
                }

                Item {
                    visible: systemControlsWidget.batteryStatus === "Charging"
                        || (systemControlsWidget.powerProfile !== "performance" && systemControlsWidget.powerProfile !== "power-saver")
                    width: 18
                    height: 10
                    anchors.verticalCenter: parent.verticalCenter

                    // Battery body
                    Rectangle {
                        id: batBody
                        width: 15
                        height: 10
                        radius: 2
                        color: "transparent"
                        border.width: 1.4
                        border.color: systemControlsWidget.batteryAccent

                        // Fill level bar
                        Rectangle {
                            x: 2.2
                            y: 2.2
                            height: parent.height - 4.4
                            radius: 1
                            width: Math.max(0, (parent.width - 4.4) * systemControlsWidget.batteryPct / 100)
                            color: systemControlsWidget.batteryAccent

                            Behavior on width { NumberAnimation { duration: 200 } }
                        }

                        // Charging bolt overlay
                        Text {
                            visible: systemControlsWidget.batteryStatus === "Charging"
                            anchors.centerIn: parent
                            text: "󱐋"
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 8
                            font.bold: true
                        }
                    }

                    // Battery positive terminal nub
                    Rectangle {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 4
                        radius: 1
                        color: systemControlsWidget.batteryAccent
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: systemControlsWidget.batteryPct + "%"
                    color: "#ffffff"
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }
}
