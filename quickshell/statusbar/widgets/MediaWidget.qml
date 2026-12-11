import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import "../../daemon/theme"

Rectangle {
    id: mediaWidget

    readonly property var activePlayer: {
        if (typeof Mpris === "undefined" || !Mpris.players) return null;
        var list = Mpris.players.values;
        for (var i = 0; i < list.length; i++) {
            if (list[i].isPlaying) return list[i];
        }
        return list.length > 0 ? list[0] : null;
    }

    readonly property bool hasMedia: activePlayer != null && (activePlayer.trackTitle || activePlayer.trackArtist)
    readonly property bool isPlaying: hasMedia && activePlayer.isPlaying

    readonly property string mediaTitleString: {
        if (!activePlayer) return "";
        var title = activePlayer.trackTitle || "Media";
        var artist = activePlayer.trackArtist || "";
        return artist.length > 0 ? (artist + " - " + title) : title;
    }

    readonly property real trackProgress: {
        if (!activePlayer || !activePlayer.length || activePlayer.length <= 0) return 0;
        return Math.max(0, Math.min(1, activePlayer.position / activePlayer.length));
    }

    function resolveIconPath(iconName) {
        if (!iconName || iconName.length === 0) return "";
        if (iconName.startsWith("/") || iconName.startsWith("file://") || iconName.startsWith("image://")) {
            return iconName;
        }
        return Quickshell.iconPath(iconName, true) || "";
    }

    function resolvePlayerIcon(player) {
        if (!player) return "";
        var candidates = [];
        if (player.desktopEntry) candidates.push(player.desktopEntry);
        if (player.identity) candidates.push(player.identity);

        for (var c = 0; c < candidates.length; c++) {
            var raw = candidates[c];
            var lower = raw.toLowerCase();
            if (typeof DesktopEntries !== "undefined") {
                var byId = DesktopEntries.byId(raw) || DesktopEntries.byId(lower);
                if (byId && byId.icon) {
                    var p = resolveIconPath(byId.icon);
                    if (p.length > 0) return p;
                }
            }
            var direct = Quickshell.iconPath(lower, true);
            if (direct) return direct;
        }
        return "";
    }

    readonly property string artSource: {
        if (!activePlayer) return "";
        if (activePlayer.trackArtUrl && activePlayer.trackArtUrl.length > 0) return activePlayer.trackArtUrl;
        return resolvePlayerIcon(activePlayer);
    }

    Timer {
        interval: 1000
        repeat: true
        running: mediaWidget.isPlaying
        onTriggered: {
            if (mediaWidget.activePlayer) {
                mediaWidget.activePlayer.positionChanged();
            }
            progressCanvas.requestPaint();
        }
    }

    onTrackProgressChanged: progressCanvas.requestPaint()

    visible: hasMedia
    height: 28
    width: hasMedia ? (mediaRow.implicitWidth + 6) : 0
    radius: 6
    color: (hasMedia && mediaHover.hovered) ? "#80262738" : ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler {
        id: mediaHover
    }

    WheelHandler {
        enabled: mediaWidget.hasMedia
        acceptedDevices: PointerDevice.AllPointerTypes
        onWheel: event => {
            var dy = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
            if (dy > 0 && mediaWidget.activePlayer && mediaWidget.activePlayer.canGoPrevious) {
                mediaWidget.activePlayer.previous();
            } else if (dy < 0 && mediaWidget.activePlayer && mediaWidget.activePlayer.canGoNext) {
                mediaWidget.activePlayer.next();
            }
        }
    }

    // Idle state (no media)
    VectorIcon {
        visible: !mediaWidget.hasMedia
        anchors.centerIn: parent
        name: "music"
        color: ThemeDaemon.textMuted
        size: 15
    }

    Row {
        id: mediaRow
        visible: mediaWidget.hasMedia
        anchors.centerIn: parent
        spacing: 6

        // Left: Circular Album Art + Progress Arc
        Item {
            width: 26
            height: 26
            anchors.verticalCenter: parent.verticalCenter

            Canvas {
                id: progressCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var cx = width / 2;
                    var cy = height / 2;
                    var r = (width / 2) - 1.5;

                    // Background track ring
                    ctx.beginPath();
                    ctx.arc(cx, cy, r, 0, Math.PI * 2);
                    ctx.lineWidth = 2;
                    ctx.strokeStyle = ThemeDaemon.bgTrack;
                    ctx.stroke();

                    // Progress arc
                    if (mediaWidget.trackProgress > 0.005) {
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + mediaWidget.trackProgress * Math.PI * 2);
                        ctx.lineWidth = 2;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = ThemeDaemon.accent;
                        ctx.stroke();
                    }
                }
            }

            // Circular clipped art
            Item {
                anchors.centerIn: parent
                width: 18
                height: 18

                Image {
                    id: artImg
                    anchors.fill: parent
                    source: mediaWidget.artSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(32, 32)
                    visible: false
                }

                Rectangle {
                    id: artMask
                    anchors.fill: parent
                    radius: 9
                    visible: false
                    layer.enabled: true
                }

                MultiEffect {
                    anchors.fill: parent
                    source: artImg
                    maskEnabled: true
                    maskSource: artMask
                    visible: artImg.status === Image.Ready
                }

                VectorIcon {
                    visible: artImg.status !== Image.Ready
                    anchors.centerIn: parent
                    name: "music"
                    color: ThemeDaemon.accent
                    size: 11
                }
            }
        }

        // Center: Marquee Media Title & Artist (old non-bold color style)
        Item {
            id: marqueeBox
            width: Math.min(marqueeText.implicitWidth, 140)
            height: 20
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            property real scrollPos: 0
            property bool needScroll: marqueeText.implicitWidth > width

            NumberAnimation on scrollPos {
                id: marqueeAnim
                running: marqueeBox.needScroll
                from: 0
                to: marqueeText.implicitWidth + 24
                duration: (marqueeText.implicitWidth + 24) * 35
                loops: Animation.Infinite
            }

            Text {
                id: marqueeText
                x: marqueeBox.needScroll ? -marqueeBox.scrollPos : 0
                anchors.verticalCenter: parent.verticalCenter
                text: mediaWidget.mediaTitleString
                color: mediaHover.hovered ? ThemeDaemon.textBody : ThemeDaemon.textSecondary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12

                Behavior on color { ColorAnimation { duration: 150 } }

                onTextChanged: {
                    marqueeBox.scrollPos = 0;
                    marqueeAnim.restart();
                }
            }

            Text {
                x: marqueeText.x + marqueeText.implicitWidth + 24
                anchors.verticalCenter: parent.verticalCenter
                visible: marqueeBox.needScroll
                text: marqueeText.text
                color: mediaHover.hovered ? ThemeDaemon.textBody : ThemeDaemon.textSecondary
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (mediaWidget.activePlayer && mediaWidget.activePlayer.canRaise) {
                        mediaWidget.activePlayer.raise();
                    }
                }
            }
        }

        // Right: Controls ([prev on hover] + [Play/Pause pill] + [next on hover])
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            // Previous Button (only on hover)
            Rectangle {
                width: mediaHover.hovered ? 20 : 0
                height: 20
                radius: 4
                clip: true
                opacity: mediaHover.hovered ? 1 : 0
                anchors.verticalCenter: parent.verticalCenter
                color: prevMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

                Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 140 } }
                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "prev"
                    color: prevMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                    size: 12
                }

                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (mediaWidget.activePlayer && mediaWidget.activePlayer.canGoPrevious) {
                            mediaWidget.activePlayer.previous();
                        }
                    }
                }
            }

            // Accent Pill Play / Pause Button
            Rectangle {
                width: 32
                height: 22
                radius: 11
                anchors.verticalCenter: parent.verticalCenter
                color: playMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.1) : ThemeDaemon.accent
                scale: playMouse.containsMouse ? 1.06 : 1.0

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }

                VectorIcon {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: mediaWidget.isPlaying ? 0 : 1
                    name: mediaWidget.isPlaying ? "pause" : "play"
                    color: ThemeDaemon.textOnAccent
                    size: 11
                }

                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (mediaWidget.activePlayer && mediaWidget.activePlayer.canTogglePlaying) {
                            mediaWidget.activePlayer.togglePlaying();
                        }
                    }
                }
            }

            // Next Button (only on hover)
            Rectangle {
                width: mediaHover.hovered ? 20 : 0
                height: 20
                radius: 4
                clip: true
                opacity: mediaHover.hovered ? 1 : 0
                anchors.verticalCenter: parent.verticalCenter
                color: nextMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

                Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 140 } }
                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "next"
                    color: nextMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                    size: 12
                }

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (mediaWidget.activePlayer && mediaWidget.activePlayer.canGoNext) {
                            mediaWidget.activePlayer.next();
                        }
                    }
                }
            }
        }
    }
}
