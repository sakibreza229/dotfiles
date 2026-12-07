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

    property var pinnedAppIds: ["kitty", "firefox", "code-oss", "org.kde.dolphin", "spotify"]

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
    width: toolsRow.implicitWidth + 10
    radius: 6
    color: ThemeDaemon.bgPill

    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    Row {
        id: toolsRow
        anchors.centerIn: parent
        spacing: 6

        // Quick Apps Button (toggles centered QuickAppsPanel)
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (appsMouse.containsMouse || quickAppsPanel.isOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: "󰀻"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                color: quickAppsPanel.isOpen ? ThemeDaemon.accent : ThemeDaemon.textSecondary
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

        // Screenshot Dock Button (launches Screenshot overlay + toolbar)
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (shotMouse.containsMouse || ScreenshotTool.overlayOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: "screenshot"
                color: ScreenshotTool.overlayOpen ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                size: 13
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

        // Clipboard Manager Button
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (clipMouse.containsMouse || ClipboardTool.isOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: "clipboard"
                color: ClipboardTool.isOpen ? ThemeDaemon.accentTertiary : ThemeDaemon.textSecondary
                size: 13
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

        // Emoji Picker Button
        Rectangle {
            width: 20
            height: 20
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: (emojiMouse.containsMouse || EmojiTool.isOpen) ? ThemeDaemon.bgHover : "transparent"

            Behavior on color { ColorAnimation { duration: 100 } }

            VectorIcon {
                anchors.centerIn: parent
                name: "emoji"
                color: EmojiTool.isOpen ? ThemeDaemon.accentYellow : ThemeDaemon.textSecondary
                size: 13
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
