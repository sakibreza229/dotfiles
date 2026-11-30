import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import "../../daemon/theme"

PanelWindow {
    id: allAppsPanel

    property bool isOpen: false
    property var screenRef: null
    property var pinnedIds: []
    property string searchQuery: ""

    signal pinToggled(string appId)

    screen: screenRef
    visible: isOpen || card.opacity > 0.01
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0

    function open() {
        searchQuery = "";
        searchInput.text = "";
        isOpen = true;
        focusTimer.restart();
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    Timer {
        id: focusTimer
        interval: 40
        repeat: false
        onTriggered: {
            if (allAppsPanel.isOpen) searchInput.forceActiveFocus();
        }
    }

    readonly property var installedApps: {
        if (typeof DesktopEntries === "undefined" || !DesktopEntries.applications) return [];
        var all = DesktopEntries.applications.values;
        var out = [];
        var q = searchQuery.trim().toLowerCase();
        for (var i = 0; i < all.length; i++) {
            var entry = all[i];
            if (!entry || entry.noDisplay) continue;
            var name = entry.name || entry.id || "";
            if (q.length > 0 && name.toLowerCase().indexOf(q) === -1 && (entry.id || "").toLowerCase().indexOf(q) === -1) {
                continue;
            }
            out.push(entry);
        }
        out.sort(function(a, b) {
            return (a.name || "").localeCompare(b.name || "");
        });
        return out;
    }

    MouseArea {
        anchors.fill: parent
        enabled: allAppsPanel.isOpen
        onClicked: allAppsPanel.close()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 440
        height: 480
        radius: 16
        color: ThemeDaemon.bgElevated
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: allAppsPanel.isOpen ? 1.0 : 0.0
        scale: allAppsPanel.isOpen ? 1.0 : 0.95
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: allAppsPanel.close()

        MouseArea {
            anchors.fill: parent
            z: -1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "All Applications"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: ThemeDaemon.textPrimary
                    Layout.fillWidth: true
                }

                Text {
                    text: allAppsPanel.installedApps.length + " apps"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    color: ThemeDaemon.textMuted
                }

                Rectangle {
                    width: 20
                    height: 20
                    radius: 5
                    color: closeMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        color: ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: allAppsPanel.close()
                    }
                }
            }

            // Search bar
            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: 9
                color: ThemeDaemon.bgPill
                border.color: searchInput.activeFocus ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                border.width: 1

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 10
                    }
                    spacing: 8

                    Text {
                        text: "󰍉"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                        color: ThemeDaemon.textMuted
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        clip: true
                        onTextChanged: allAppsPanel.searchQuery = text

                        Text {
                            visible: parent.text.length === 0
                            text: "Search installed apps..."
                            color: ThemeDaemon.textMuted
                            font: parent.font
                        }
                    }
                }
            }

            // Apps List
            ListView {
                id: appsList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: allAppsPanel.installedApps

                ScrollBar.vertical: ScrollBar {
                    width: 4
                    policy: appsList.contentHeight > appsList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: ThemeDaemon.textMuted
                    }
                    background: Item {}
                }

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    readonly property bool isPinned: allAppsPanel.pinnedIds.indexOf(modelData.id) !== -1

                    width: appsList.width - 6
                    height: 44
                    radius: 10
                    color: rowMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                    Behavior on color { ColorAnimation { duration: 100 } }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            allAppsPanel.close();
                            appRow.modelData.execute();
                        }
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 10

                        IconImage {
                            implicitSize: 24
                            source: {
                                var p = Quickshell.iconPath(appRow.modelData.icon, true);
                                return p ? p : Quickshell.iconPath("application-x-executable", true);
                            }
                        }

                        Text {
                            text: appRow.modelData.name || appRow.modelData.id
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: ThemeDaemon.textPrimary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        // Pin / Unpin button
                        Rectangle {
                            width: 66
                            height: 24
                            radius: 6
                            z: 2
                            color: appRow.isPinned
                                ? (pinMouse.containsMouse ? Qt.darker(ThemeDaemon.accent, 1.15) : ThemeDaemon.accent)
                                : (pinMouse.containsMouse ? ThemeDaemon.bgTrack : ThemeDaemon.bgBase)

                            Behavior on color { ColorAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: appRow.isPinned ? "Pinned" : "Pin"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                color: appRow.isPinned ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                            }

                            MouseArea {
                                id: pinMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    mouse.accepted = true;
                                    allAppsPanel.pinToggled(appRow.modelData.id);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
