import QtQuick
import Quickshell
import Quickshell.Io
import "../../tools"
import "../../daemon/theme"
import "../../panel"

Rectangle {
    id: quickToolsWidget

    property var screenRef: null
    property real panelAnchorX: 12

    property var pinnedAppIds: ["kitty", "firefox", "code-oss", "nemo", "spotify"]

    function saveAppsState() {
        var payload = JSON.stringify({ pinnedAppIds: pinnedAppIds });
        var b64 = Qt.btoa(unescape(encodeURIComponent(payload)));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' '" + b64 + "' | base64 -d > \"$HOME/.cache/quickshell/quickapps.json\""
        ]);
    }

    function togglePinnedApp(appId) {
        if (!appId) return;
        var next = pinnedAppIds.slice();
        var idx = next.indexOf(appId);
        if (idx !== -1) next.splice(idx, 1);
        else next.push(appId);
        pinnedAppIds = next;
        saveAppsState();
    }

    Process {
        id: loadAppsProc
        command: ["sh", "-c", "cat \"$HOME/.cache/quickshell/quickapps.json\" 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    if (parsed && Array.isArray(parsed.pinnedAppIds)) {
                        quickToolsWidget.pinnedAppIds = parsed.pinnedAppIds;
                    }
                } catch (e) {}
            }
        }
    }

    AllAppsPanel {
        id: allAppsPanel
        screenRef: quickToolsWidget.screenRef
        pinnedIds: quickToolsWidget.pinnedAppIds
        onPinToggled: appId => quickToolsWidget.togglePinnedApp(appId)
    }

    QuickAppsPanel {
        id: quickAppsPanel
        screenRef: quickToolsWidget.screenRef
        pinnedIds: quickToolsWidget.pinnedAppIds
        onAllAppsRequested: allAppsPanel.open()
        onPinToggled: appId => quickToolsWidget.togglePinnedApp(appId)
    }

    height: 28
    width: toolsRow.implicitWidth + 6
    radius: 6
    color: ThemeDaemon.bgPill

    property bool utilityExpanded: false

    Timer {
        id: utilityCloseTimer
        interval: 140
        repeat: false
        onTriggered: {
            if (!utilityHover.hovered) {
                quickToolsWidget.utilityExpanded = false;
            }
        }
    }

    Row {
        id: toolsRow
        anchors.centerIn: parent
        spacing: 3

        // Quick Apps Icon (toggles centered QuickAppsPanel)
        Item {
            width: 18
            height: 22
            anchors.verticalCenter: parent.verticalCenter

            Text {
                anchors.centerIn: parent
                text: "󰀻"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
                color: quickAppsPanel.isOpen
                    ? ThemeDaemon.accent
                    : (appsMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary)
                Behavior on color { ColorAnimation { duration: 100 } }
            }

            MouseArea {
                id: appsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: quickAppsPanel.toggle()
            }
        }

        // Combined Tools Drawer (Screenshot + Clipboard + Emoji, expands on hover)
        Item {
            id: utilityDrawer
            height: 22
            width: quickToolsWidget.utilityExpanded ? expandedToolsRow.implicitWidth : 18
            anchors.verticalCenter: parent.verticalCenter
            clip: true

            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            HoverHandler {
                id: utilityHover
                onHoveredChanged: {
                    if (hovered) {
                        utilityCloseTimer.stop();
                        quickToolsWidget.utilityExpanded = true;
                    } else {
                        utilityCloseTimer.restart();
                    }
                }
            }

            // Single collapsed icon
            Item {
                width: 18
                height: 22
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                opacity: quickToolsWidget.utilityExpanded ? 0.0 : 1.0
                visible: opacity > 0.01

                Behavior on opacity { NumberAnimation { duration: 110 } }

                VectorIcon {
                    anchors.centerIn: parent
                    name: "tools"
                    color: (ScreenshotTool.overlayOpen || ClipboardTool.isOpen || EmojiTool.isOpen)
                        ? ThemeDaemon.accent
                        : ThemeDaemon.textSecondary
                    size: 15
                }
            }

            // Expanded 3 tool icons
            Row {
                id: expandedToolsRow
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                opacity: quickToolsWidget.utilityExpanded ? 1.0 : 0.0
                visible: opacity > 0.01

                Behavior on opacity { NumberAnimation { duration: 140 } }

                // Screenshot Icon (launches Screenshot overlay + toolbar)
                Item {
                    width: 18
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter

                    VectorIcon {
                        anchors.centerIn: parent
                        name: "screenshot"
                        color: ScreenshotTool.overlayOpen
                            ? ThemeDaemon.accent
                            : (shotMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary)
                        size: 15
                    }

                    MouseArea {
                        id: shotMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (quickAppsPanel.isOpen) quickAppsPanel.close();
                            ScreenshotTool.captureRegion();
                        }
                    }
                }

                // Clipboard Manager Icon
                Item {
                    width: 18
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter

                    VectorIcon {
                        anchors.centerIn: parent
                        name: "clipboard"
                        color: ClipboardTool.isOpen
                            ? ThemeDaemon.accentTertiary
                            : (clipMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary)
                        size: 15
                    }

                    MouseArea {
                        id: clipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (quickAppsPanel.isOpen) quickAppsPanel.close();
                            ClipboardTool.toggle(quickToolsWidget.panelAnchorX);
                        }
                    }
                }

                // Emoji Picker Icon
                Item {
                    width: 18
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter

                    VectorIcon {
                        anchors.centerIn: parent
                        name: "emoji"
                        color: EmojiTool.isOpen
                            ? ThemeDaemon.accentYellow
                            : (emojiMouse.containsMouse ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary)
                        size: 15
                    }

                    MouseArea {
                        id: emojiMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (quickAppsPanel.isOpen) quickAppsPanel.close();
                            EmojiTool.toggle();
                        }
                    }
                }
            }
        }
    }
}
