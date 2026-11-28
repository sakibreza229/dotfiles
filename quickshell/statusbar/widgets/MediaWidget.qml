import QtQuick
import Quickshell.Services.Mpris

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

    height: 28
    width: mediaWidget.hasMedia ? (mediaRow.implicitWidth + 12) : 28
    radius: 6
    color: (mediaWidget.hasMedia && mediaHover.hovered) ? "#80262738" : "#4d1e1e2e"

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler {
        id: mediaHover
    }

    Row {
        id: mediaRow
        anchors.centerIn: parent
        spacing: mediaWidget.hasMedia ? 5 : 0

        // Music / Cava Equalizer Indicator (visible when NOT hovered or when no media is active)
        Rectangle {
            readonly property bool isPlaying: mediaWidget.hasMedia && mediaWidget.activePlayer != null && mediaWidget.activePlayer.isPlaying

            width: (mediaWidget.hasMedia && mediaHover.hovered) ? 0 : 16
            height: 18
            clip: true
            color: "transparent"
            anchors.verticalCenter: parent.verticalCenter
            opacity: (mediaWidget.hasMedia && mediaHover.hovered) ? 0 : 1

            Behavior on width { NumberAnimation { duration: 150 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }

            // Cava-style animated bars when playing
            Row {
                visible: parent.isPlaying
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
                        color: "#a6e3a1"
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

            // Static icon when paused or no media is active
            VectorIcon {
                visible: !parent.isPlaying
                anchors.centerIn: parent
                name: !mediaWidget.hasMedia ? "music" : "play"
                color: mediaWidget.hasMedia ? "#a6e3a1" : "#6c7086"
                size: 13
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
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11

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
                color: "#ffffff"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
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

        // Interactive Controls Row (reveals on hover at right with dot separator)
        Row {
            id: controlsRow
            visible: mediaWidget.hasMedia
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            clip: true
            width: mediaHover.hovered ? implicitWidth : 0
            opacity: mediaHover.hovered ? 1 : 0

            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 150 } }

            // Divider Dot
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: "#45475a"
                font.pixelSize: 10
            }

            // Previous Button
            Rectangle {
                width: 18
                height: 18
                radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: prevMouse.containsMouse ? "#313244" : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "prev"
                    color: prevMouse.containsMouse ? "#cdd6f4" : "#a6adc8"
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

            // Play / Pause Button
            Rectangle {
                width: 18
                height: 18
                radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: playMouse.containsMouse ? "#313244" : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: (mediaWidget.activePlayer && mediaWidget.activePlayer.isPlaying) ? "pause" : "play"
                    color: (mediaWidget.activePlayer && mediaWidget.activePlayer.isPlaying) ? "#a6e3a1" : "#89b4fa"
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

            // Next Button
            Rectangle {
                width: 18
                height: 18
                radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: nextMouse.containsMouse ? "#313244" : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "next"
                    color: nextMouse.containsMouse ? "#cdd6f4" : "#a6adc8"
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
        }
    }
}
