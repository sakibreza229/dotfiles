import QtQuick
import Quickshell
import Quickshell.Io

Rectangle {
    id: connectivityWidget

    property bool expanded: false
    property bool wifiEnabled: true
    property bool wifiConnected: false
    property bool btPowered: false
    property bool btConnected: false
    property bool micMuted: false

    function toggleWifi() {
        var next = !wifiEnabled;
        wifiEnabled = next;
        if (!next) wifiConnected = false;
        Quickshell.execDetached(["nmcli", "radio", "wifi", next ? "on" : "off"]);
    }

    function toggleBluetooth() {
        var next = !btPowered;
        btPowered = next;
        if (!next) btConnected = false;
        Quickshell.execDetached(["bluetoothctl", "power", next ? "on" : "off"]);
    }

    function toggleMicMute() {
        micMuted = !micMuted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
    }

    Process {
        id: getNetBtProc
        command: [
            "sh", "-c",
            "wifi_radio=$(nmcli radio wifi 2>/dev/null || echo disabled); " +
            "wifi_state=$(nmcli -t -f TYPE,STATE device 2>/dev/null | grep -m1 '^wifi:' | cut -d: -f2); " +
            "bt_pow=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2; exit}'); " +
            "bt_conn=$(bluetoothctl devices Connected 2>/dev/null | head -n1); " +
            "printf '%s|%s|%s|%s\\n' \"$wifi_radio\" \"$wifi_state\" \"$bt_pow\" \"${bt_conn:+yes}\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.trim().split("|");
                if (parts.length >= 4) {
                    connectivityWidget.wifiEnabled = (parts[0] === "enabled");
                    connectivityWidget.wifiConnected = (parts[1] === "connected");
                    connectivityWidget.btPowered = (parts[2] === "yes");
                    connectivityWidget.btConnected = (parts[3] === "yes");
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: {
            if (!getNetBtProc.running) {
                getNetBtProc.running = true;
            }
        }
    }

    Process {
        id: getMicProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                connectivityWidget.micMuted = data.trim().indexOf("[MUTED]") !== -1;
            }
        }
    }

    Process {
        id: micWatcher
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("source") !== -1 || line.indexOf("server") !== -1) {
                    if (!getMicProc.running) {
                        getMicProc.running = true;
                    }
                }
            }
        }
    }

    height: 28
    width: connRow.implicitWidth + 10
    radius: 6
    color: "#4d1e1e2e"

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Row {
        id: connRow
        anchors.centerIn: parent
        spacing: 6

        // Chevron Toggle Button
        Rectangle {
            width: 18
            height: 18
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (connChevronMouse.containsMouse || connectivityWidget.expanded) ? "#80313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: connectivityWidget.expanded ? "chevron-right" : "chevron-left"
                color: connectivityWidget.expanded ? "#89b4fa" : "#a6adc8"
                size: 12
            }

            MouseArea {
                id: connChevronMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: connectivityWidget.expanded = !connectivityWidget.expanded
            }
        }

        // Wi-Fi Toggle Icon
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: wifiMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: connectivityWidget.wifiEnabled ? "wifi" : "wifi-off"
                level: connectivityWidget.wifiConnected ? 3 : 1
                color: connectivityWidget.wifiEnabled ? (connectivityWidget.wifiConnected ? "#89b4fa" : "#a6adc8") : "#6c7086"
                size: 14
            }

            MouseArea {
                id: wifiMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: connectivityWidget.toggleWifi()
            }
        }

        // Bluetooth Toggle Icon
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: btMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: connectivityWidget.btPowered ? "bluetooth" : "bluetooth-off"
                color: connectivityWidget.btPowered ? (connectivityWidget.btConnected ? "#89b4fa" : "#cba6f7") : "#6c7086"
                size: 14
            }

            MouseArea {
                id: btMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: connectivityWidget.toggleBluetooth()
            }
        }

        // Microphone Mute Toggle Icon (visible when expanded)
        Rectangle {
            visible: connectivityWidget.expanded
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: micMouse.containsMouse ? "#313244" : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: connectivityWidget.micMuted ? "mic-off" : "mic"
                color: connectivityWidget.micMuted ? "#f38ba8" : "#a6e3a1"
                size: 14
            }

            MouseArea {
                id: micMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: connectivityWidget.toggleMicMute()
            }
        }
    }
}
