import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "widgets"

PanelWindow {
    id: root

    // Supports standalone execution and multi-monitor delegate
    property var modelData: null
    property string wallpaperSource: ""
    screen: modelData

    signal launcherRequested()

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 38
    color: "transparent"

    margins {
        top: 4
        left: 8
        right: 8
        bottom: 0
    }

    // Hyprland state shared by WorkspaceWidget and ActiveAppWidget
    property int currentWsId: 1
    property string activeTitle: ""
    property string activeAppClass: ""

    // Accordion state: only one chevron group can be expanded at a time
    property string activeExpandedGroup: ""

    function toggleExpandedGroup(name) {
        activeExpandedGroup = (activeExpandedGroup === name) ? "" : name;
    }

    PowerProfilePanel {
        id: powerProfilePanel
        screenRef: root.screen
        wallpaperSource: root.wallpaperSource
        anchorX: rightSection.x + systemControlsWidget.x + systemControlsWidget.width + root.margins.left
        activeProfile: systemControlsWidget.powerProfile
        onProfileSelected: profileId => systemControlsWidget.setPowerProfile(profileId)
    }

    readonly property bool anyBatteryHovered: systemControlsWidget.batteryHovered || powerProfilePanel.cardHovered

    onAnyBatteryHoveredChanged: {
        if (anyBatteryHovered) {
            powerProfileCloseTimer.stop();
            powerProfilePanel.open();
        } else {
            powerProfileCloseTimer.restart();
        }
    }

    Timer {
        id: powerProfileCloseTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (!root.anyBatteryHovered) {
                powerProfilePanel.close();
            }
        }
    }

    Process {
        id: initWindowProc
        command: ["hyprctl", "activewindow", "-j"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    var obj = JSON.parse(data);
                    if (obj.class) root.activeAppClass = obj.class;
                    if (obj.title) root.activeTitle = obj.title;
                    if (obj.workspace && obj.workspace.id) root.currentWsId = obj.workspace.id;
                } catch(e) {}
            }
        }
    }

    Socket {
        id: hyprSocket
        path: Hyprland.eventSocketPath
        connected: Hyprland.eventSocketPath.length > 0
        parser: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                var str = line.trim();
                if (str.startsWith("workspace>>")) {
                    var ws = parseInt(str.substring(11));
                    if (!isNaN(ws) && ws > 0) root.currentWsId = ws;
                } else if (str.startsWith("activewindow>>")) {
                    var rest = str.substring(14);
                    var comma = rest.indexOf(",");
                    var cls = (comma !== -1) ? rest.substring(0, comma).trim() : rest.trim();
                    var title = (comma !== -1) ? rest.substring(comma + 1).trim() : "";
                    root.activeAppClass = cls;
                    root.activeTitle = title;
                }
            }
        }
    }

    // Rounded-corner frosted-glass blur of the wallpaper behind the bar
    Item {
        id: barBlurSourceBox
        anchors.fill: barBackground
        visible: false
        clip: true
        layer.enabled: true

        Image {
            x: -root.margins.left
            y: -root.margins.top
            width: root.screen ? root.screen.width : 1920
            height: root.screen ? root.screen.height : 1080
            source: root.wallpaperSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Rectangle {
        id: barBlurMask
        anchors.fill: barBackground
        radius: 10
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: barBackground
        source: barBlurSourceBox
        visible: root.wallpaperSource.length > 0
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: barBlurMask
    }

    Rectangle {
        id: barBackground
        anchors.fill: parent
        radius: 10
        color: "#4d181825"
        border.color: "#33cdd6f4"
        border.width: 1

        HoverHandler {
            id: barHover
            onHoveredChanged: {
                if (!hovered) {
                    root.activeExpandedGroup = "";
                }
            }
        }

        // ─── Left Section ──────────────────────────────────────────────────
        Row {
            id: leftSection
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            ArchButton {
                onClicked: root.launcherRequested()
            }

            WorkspaceWidget {
                currentWsId: root.currentWsId
            }

            ActiveAppWidget {
                activeAppClass: root.activeAppClass
            }

            SystemTrayWidget {
                id: systemTrayWidget
            }
            
            PerformanceWidget {
                id: performanceWidget
                screenRef: root.screen
                wallpaperSource: root.wallpaperSource
                panelAnchorX: leftSection.x + performanceWidget.x + root.margins.left
            }
        }

        // ─── Center Section ────────────────────────────────────────────────
        Row {
            id: centerSection
            anchors.centerIn: parent
            spacing: 5

            CoffeeButton {}
            NightLightButton {}
            DateTimeWidget {}
            MediaWidget {}
        }

        // ─── Right Section ─────────────────────────────────────────────────
        Row {
            id: rightSection
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            QuickToolsWidget {
                id: quickToolsWidget
                screenRef: root.screen
                wallpaperSource: root.wallpaperSource
                panelAnchorX: rightSection.x + quickToolsWidget.x + root.margins.left
            }
            ConnectivityWidget {}
            SystemControlsWidget {
                id: systemControlsWidget
            }
            NotificationButton {}
            PowerButton {}
        }
    }
}
