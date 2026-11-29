import QtQuick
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

    readonly property string mediaTitleString: {
        if (!activePlayer) return "";
        var title = activePlayer.trackTitle || "Media";
        var artist = activePlayer.trackArtist || "";
        return artist.length > 0 ? (title + " • " + artist) : title;
    }

    readonly property bool hasMedia: activePlayer != null && (activePlayer.trackTitle || activePlayer.trackArtist)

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
                if (DesktopEntries.applications) {
                    var apps = DesktopEntries.applications.values;
                    for (var i = 0; i < apps.length; i++) {
                        var app = apps[i];
                        if (!app || !app.icon) continue;
                        var appId = (app.id || "").toLowerCase();
                        var wmClass = (app.startupClass || "").toLowerCase();
                        var appName = (app.name || "").toLowerCase();
                        if (appId === lower || wmClass === lower || appName === lower) {
                            var found = resolveIconPath(app.icon);
                            if (found.length > 0) return found;
                        }
                    }
                }
            }

            var direct = Quickshell.iconPath(lower, true);
            if (direct) return direct;

            var parts = lower.split(/\s+/);
            if (parts.length > 1) {
                var lastWord = Quickshell.iconPath(parts[parts.length - 1], true);
                if (lastWord) return lastWord;
            }
        }
        return "";
    }

    readonly property string playerIcon: resolvePlayerIcon(activePlayer)

    height: 28
    width: mediaWidget.hasMedia ? (mediaRow.implicitWidth + 12) : 28
    radius: 6
    color: (mediaWidget.hasMedia && mediaHover.hovered) ? "#80262738" : ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler {
        id: mediaHover
    }

    Row {
        id: mediaRow
        anchors.centerIn: parent
        spacing: mediaWidget.hasMedia ? 5 : 0

        // Music / Cava Equalizer / Active App Icon Indicator
        Rectangle {
            readonly property bool isPlaying: mediaWidget.hasMedia && mediaWidget.activePlayer != null && mediaWidget.activePlayer.isPlaying
            readonly property bool showAppIcon: mediaWidget.hasMedia && (!isPlaying || mediaHover.hovered)

            width: 16
            height: 18
            clip: true
            color: "transparent"
            anchors.verticalCenter: parent.verticalCenter

            // Cava-style animated bars when playing and not hovered
            Row {
                visible: parent.isPlaying && !mediaHover.hovered
                anchors.centerIn: parent
                height: 12
                spacing: 2

                Repeater {
                    model: [
                        { minH: 3, maxH: 12, dur: 260 },
                        { minH: 4, maxH: 10, dur: 340 },
                        { minH: 3, maxH: 12, dur: 220 },
                        { minH: 4, maxH: 9,  dur: 300 }
                    ]

                    Rectangle {
                        required property var modelData
                        width: 2
                        height: modelData.minH
                        radius: 1
                        color: ThemeDaemon.accentGreen
                        anchors.bottom: parent.bottom

                        SequentialAnimation on height {
                            running: mediaWidget.hasMedia && mediaWidget.activePlayer != null && mediaWidget.activePlayer.isPlaying && !mediaHover.hovered
                            loops: Animation.Infinite
                            NumberAnimation {
                                from: modelData.minH
                                to: modelData.maxH
                                duration: modelData.dur
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                from: modelData.maxH
                                to: modelData.minH
                                duration: modelData.dur
                                easing.type: Easing.InOutSine
                            }
                        }
                    }
                }
            }

            // Active media app icon when paused or hovered
            Image {
                visible: parent.showAppIcon && mediaWidget.playerIcon.length > 0
                anchors.centerIn: parent
                width: 14
                height: 14
                source: mediaWidget.playerIcon
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(16, 16)
                smooth: true
                asynchronous: true
            }

            // Fallback / Inactive icon
            VectorIcon {
                visible: !mediaWidget.hasMedia || (parent.showAppIcon && mediaWidget.playerIcon.length === 0)
                anchors.centerIn: parent
                name: "music"
                color: mediaWidget.hasMedia ? ThemeDaemon.accentGreen : ThemeDaemon.textMuted
                size: 13
            }
        }

        // Interactive Controls Row (reveals on hover at left with dot separator)
        Row {
            id: controlsRow
            visible: mediaWidget.hasMedia
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            clip: true
            width: mediaHover.hovered ? implicitWidth : 0
            opacity: mediaHover.hovered ? 1 : 0

            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 150 } }

            // Previous Button
            Rectangle {
                width: 18
                height: 18
                radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: prevMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "prev"
                    color: prevMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                    size: 11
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

            // Circle Play / Pause Button (matches screenshot)
            Rectangle {
                width: 20
                height: 20
                radius: 10
                anchors.verticalCenter: parent.verticalCenter
                color: playMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.textBody
                scale: playMouse.containsMouse ? 1.08 : 1.0

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                VectorIcon {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: (mediaWidget.activePlayer && mediaWidget.activePlayer.isPlaying) ? 0 : 1
                    name: (mediaWidget.activePlayer && mediaWidget.activePlayer.isPlaying) ? "pause" : "play"
                    color: ThemeDaemon.bgBase
                    size: 10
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

            // Next Button
            Rectangle {
                width: 18
                height: 18
                radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: nextMouse.containsMouse ? ThemeDaemon.bgTrack : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "next"
                    color: nextMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                    size: 11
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

            // Divider Dot
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 10
            }
        }

        // Marquee Media Title & Artist
        Item {
            id: marqueeBox
            visible: mediaWidget.hasMedia
            width: Math.min(marqueeText.implicitWidth, 140)
            height: 18
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            property real scrollPos: 0
            property bool needScroll: marqueeText.implicitWidth > width

            NumberAnimation on scrollPos {
                id: marqueeAnim
                running: marqueeBox.needScroll
                paused: mediaHover.hovered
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
                font.pixelSize: 11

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
                font.pixelSize: 11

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
    }
}
