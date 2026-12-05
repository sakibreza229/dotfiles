import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../daemon/theme"
import "../../daemon/connectivity"
import "../../tools"
import "../../statusbar/widgets"
import ".."

Rectangle {
    id: gridRoot

    property bool dnd: false
    property bool awakeActive: false
    signal toggleDnd()
    signal toggleAwake()
    signal closePanel()

    Layout.fillWidth: true
    Layout.preferredHeight: quickGrid.implicitHeight + 20
    radius: 20
    color: ThemeDaemon.bgPill
    border.color: ThemeDaemon.borderSoft
    border.width: 1

    GridLayout {
        id: quickGrid
        anchors.fill: parent
        anchors.margins: 10
        columns: 6
        rowSpacing: 10
        columnSpacing: 6

        Repeater {
            model: [
                { id: "dnd",     label: "Silence", icon: gridRoot.dnd ? "bell-off" : "bell",           active: gridRoot.dnd },
                { id: "awake",   label: "Awake",   icon: "coffee",                                      active: gridRoot.awakeActive },
                { id: "dark",    label: "Dark",    icon: "moon",                                        active: ThemeDaemon.isDark },
                { id: "night",   label: "Night",   icon: "sun",                                         active: ThemeDaemon.nightLightActive },
                { id: "mic",     label: "Mic",     icon: MicDaemon.muted ? "mic-off" : "mic",           active: !MicDaemon.muted },
                { id: "theme",   label: "Theme",   icon: "balance",                                     active: false },
                { id: "capture", label: "Capture", icon: "screenshot",                                  active: false },
                { id: "record",  label: "Record",  icon: "record",                                      active: ScreenshotTool.isRecording },
                { id: "picker",  label: "Picker",  icon: "colorpicker",                                 active: false },
                { id: "emoji",   label: "Emoji",   icon: "emoji",                                       active: false },
                { id: "timer",   label: "Timer",   icon: "clock",                                       active: false },
                { id: "clip",    label: "Clip",    icon: "clipboard",                                   active: false }
            ]

            delegate: ColumnLayout {
                id: gridTile
                required property var modelData
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 42
                    height: 42
                    radius: 13
                    color: gridTile.modelData.active
                        ? ThemeDaemon.accent
                        : (gtMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgHoverSoft)

                    Behavior on color { ColorAnimation { duration: 130 } }

                    VectorIcon {
                        anchors.centerIn: parent
                        name: gridTile.modelData.icon
                        color: gridTile.modelData.active ? ThemeDaemon.bgBase : ThemeDaemon.textPrimary
                        size: 16
                    }

                    MouseArea {
                        id: gtMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var id = gridTile.modelData.id;
                            if (id === "dnd") gridRoot.toggleDnd();
                            else if (id === "awake") gridRoot.toggleAwake();
                            else if (id === "dark") ThemeDaemon.toggleDarkMode();
                            else if (id === "night") ThemeDaemon.toggleNightLight();
                            else if (id === "mic") MicDaemon.toggleMute();
                            else if (id === "theme") { gridRoot.closePanel(); Quickshell.execDetached(["quickshell", "ipc", "call", "theme", "toggle"]); }
                            else if (id === "capture") { gridRoot.closePanel(); ScreenshotTool.captureRegion(); }
                            else if (id === "record") {
                                gridRoot.closePanel();
                                if (ScreenshotTool.isRecording) ScreenshotTool.stopRecording();
                                else ScreenshotTool.openInMode("record");
                            }
                            else if (id === "picker") { gridRoot.closePanel(); ColorPickerTool.toggle(); }
                            else if (id === "emoji") { gridRoot.closePanel(); EmojiTool.toggle(); }
                            else if (id === "timer") { gridRoot.closePanel(); TimerTool.toggle(); }
                            else if (id === "clip") { gridRoot.closePanel(); ClipboardTool.toggle(); }
                        }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: gridTile.modelData.label
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 9
                    color: ThemeDaemon.textSecondary
                    elide: Text.ElideRight
                }
            }
        }
    }
}
