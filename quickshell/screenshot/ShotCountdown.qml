import QtQuick
import "../daemon/theme"

Rectangle {
    id: countdownRoot

    property int remaining: 0
    signal finished()

    visible: remaining > 0
    anchors.centerIn: parent
    width: 96
    height: 96
    radius: 48
    color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.92)
    border.color: ThemeDaemon.accent
    border.width: 2

    function start(seconds) {
        remaining = seconds;
        tickTimer.restart();
    }

    function cancel() {
        tickTimer.stop();
        remaining = 0;
    }

    Timer {
        id: tickTimer
        interval: 1000
        repeat: true
        onTriggered: {
            if (countdownRoot.remaining > 1) {
                countdownRoot.remaining -= 1;
            } else {
                tickTimer.stop();
                countdownRoot.remaining = 0;
                countdownRoot.finished();
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: countdownRoot.remaining
        color: ThemeDaemon.accent
        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
        font.pixelSize: 34
        font.weight: Font.Bold
    }
}
