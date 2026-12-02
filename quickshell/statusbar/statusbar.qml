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
        border.color: ThemeDaemon.border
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

            Rectangle {
                width: 1
                height: 16
                radius: 0.5
                color: ThemeDaemon.border
                anchors.verticalCenter: parent.verticalCenter
            }

            WorkspaceWidget {}

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 9
            }

            SystemTrayWidget {
                id: systemTrayWidget
                screenRef: root.screen
                panelAnchorX: leftSection.x + systemTrayWidget.x + root.margins.left
            }

            Text {
                visible: systemTrayWidget.visible
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 9
            }

            ActiveAppWidget {}

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 9
            }

            QuickToolsWidget {
                id: quickToolsWidget
                screenRef: root.screen
                panelAnchorX: leftSection.x + quickToolsWidget.x + (quickToolsWidget.width / 2) + root.margins.left
            }

            MediaWidget {}
        }

        // ─── Center Section ────────────────────────────────────────────────
        Row {
            id: centerSection
            anchors.centerIn: parent
            spacing: 5

            CoffeeButton {}
            DashboardButton {}

            // Date + Time single pill group
            Rectangle {
                height: 28
                width: dateTimeGroupRow.implicitWidth + 16
                radius: 6
                color: ThemeDaemon.bgPill

                Row {
                    id: dateTimeGroupRow
                    anchors.centerIn: parent
                    spacing: 6

                    DateWidget {
                        screenRef: root.screen
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "•"
                        color: ThemeDaemon.textMuted
                        font.pixelSize: 9
                    }

                    TimeWidget {}
                }
            }

            // MediaWidget {}
            CenterActionButton {}
        }

        // ─── Right Section ─────────────────────────────────────────────────
        Row {
            id: rightSection
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            ConnectivityWidget {
                id: connectivityWidget
                screenRef: root.screen
                panelAnchorX: rightSection.x + connectivityWidget.x + root.margins.left
            }

            // Recorder Indicator
            ScreenRecorderIndicatorWidget {}

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 9
            }

            PerformanceWidget {
                id: performanceWidget
                screenRef: root.screen
                panelAnchorX: rightSection.x + performanceWidget.x + root.margins.left
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 9
            }

            SystemControlsWidget {
                id: systemControlsWidget
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "•"
                color: ThemeDaemon.textMuted
                font.pixelSize: 9
            }

            NotificationButton {
                panel: notificationPanel
            }
            PowerButton {}
        }
    }
}
