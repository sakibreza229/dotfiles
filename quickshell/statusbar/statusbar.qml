import QtQuick
import Quickshell
import "../daemon/system"
import "widgets"
import "../daemon/theme"

PanelWindow {
    id: root

    // Supports standalone execution and multi-monitor delegate
    property var modelData: null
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

    // Accordion state: only one chevron group can be expanded at a time
    property string activeExpandedGroup: ""

    function toggleExpandedGroup(name) {
        activeExpandedGroup = (activeExpandedGroup === name) ? "" : name;
    }

    NotificationPanel {
        id: notificationPanel
    }

    PowerProfilePanel {
        id: powerProfilePanel
        screenRef: root.screen
        anchorX: rightSection.x + systemControlsWidget.x + systemControlsWidget.width + root.margins.left
        activeProfile: PowerProfileDaemon.activeProfile
        onProfileSelected: profileId => PowerProfileDaemon.setProfile(profileId)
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

    Rectangle {
        id: barBackground
        anchors.fill: parent
        radius: 10
        color: ThemeDaemon.bgBase
        border.color: ThemeDaemon.borderOuter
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

            WorkspaceWidget {}

            ActiveAppWidget {}

            SystemTrayWidget {
                id: systemTrayWidget
            }
            
            QuickToolsWidget {
                id: quickToolsWidget
                screenRef: root.screen
                panelAnchorX: leftSection.x + quickToolsWidget.x + root.margins.left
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

            ConnectivityWidget {}
            PerformanceWidget {
                id: performanceWidget
                screenRef: root.screen
                panelAnchorX: rightSection.x + performanceWidget.x + root.margins.left
            }
            SystemControlsWidget {
                id: systemControlsWidget
            }
            NotificationButton {
                panel: notificationPanel
            }
            PowerButton {}
        }
    }
}
