import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../daemon/hyprland"
import "../daemon/theme"
import "../cursortrail"

PanelWindow {
    id: settingsPanel

    property bool isOpen: false
    property string activePage: "home" // "home" | "statusbar" | "widgets" | "workspace" | "appearance" | "coming_soon"
    property string comingSoonTitle: ""
    property string comingSoonReturnPage: "home"

    readonly property var cfg: HyprlandDaemon.wsConfig || ({})

    readonly property var wsTypes: [
        { id: "dot",    name: "Dot",            desc: "Minimal dots with active pill" },
        { id: "ring",   name: "Ring",           desc: "Rings with inner occupied dot" },
        { id: "square", name: "Square",         desc: "Rounded squares with active bar" },
        { id: "number", name: "Desktop Number", desc: "Numeric badges (1 – N)" }
    ]

    readonly property var colorSwatches: [
        "#89b4fa", "#00ff88", "#00e5ff", "#c084fc", "#ff2a55", "#ff70b8", "#ffb000", "#ffffff", "#6c7086"
    ]

    readonly property var trailColorSwatches: [
        "#000000", "#ffffff", "#89b4fa", "#00ff88", "#00e5ff", "#c084fc", "#ff2a55", "#ff70b8", "#ffb000"
    ]

    readonly property var widgetEntries: [
        { id: "workspace",    name: "Workspace Switcher", desc: "Indicator type, size, count & colors", ready: true },
        { id: "datetime",     name: "Date & Time",        desc: "Format, seconds & calendar options",   ready: false },
        { id: "media",        name: "Media Player",       desc: "Marquee speed, art & hover controls",  ready: false },
        { id: "quickapps",    name: "Quick Apps",         desc: "Dock layout & pinned apps",            ready: false },
        { id: "tray",         name: "System Tray",        desc: "Tray drawer & icon sizing",            ready: false },
        { id: "performance",  name: "Performance",        desc: "Metrics, polling & panel sections",    ready: false },
        { id: "notifications",name: "Notifications",      desc: "Popup duration, DND & quick toggles",  ready: false }
    ]

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    focusable: isOpen
    exclusiveZone: 0
    visible: isOpen || card.opacity > 0.01

    function open()   { activePage = "home"; isOpen = true; }
    function close()  { isOpen = false; }
    function toggle() { isOpen ? close() : open(); }

    function goBack() {
        if (activePage === "workspace") activePage = "widgets";
        else if (activePage === "coming_soon") activePage = comingSoonReturnPage;
        else if (activePage === "statusbar" || activePage === "widgets" || activePage === "appearance") activePage = "home";
        else close();
    }

    readonly property string pageTitle: {
        if (activePage === "statusbar") return "Statusbar";
        if (activePage === "widgets") return "Widgets";
        if (activePage === "workspace") return "Workspace Switcher";
        if (activePage === "appearance") return "Appearance";
        if (activePage === "coming_soon") return comingSoonTitle || "Settings";
        return "Settings";
    }

    MouseArea {
        anchors.fill: parent
        enabled: settingsPanel.isOpen
        onClicked: settingsPanel.close()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 440
        height: 540
        radius: 16
        color: ThemeDaemon.bgElevated
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: settingsPanel.isOpen ? 1.0 : 0.0
        scale: settingsPanel.isOpen ? 1.0 : 0.95
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        focus: settingsPanel.isOpen
        Keys.onEscapePressed: settingsPanel.goBack()

        MouseArea {
            anchors.fill: parent
            z: -1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header with Back button when inside a subpage
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    visible: settingsPanel.activePage !== "home"
                    width: 24
                    height: 24
                    radius: 6
                    color: backMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        anchors.centerIn: parent
                        text: "←"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        color: ThemeDaemon.textPrimary
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: settingsPanel.goBack()
                    }
                }

                Text {
                    visible: settingsPanel.activePage === "home"
                    text: "󰒓"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: ThemeDaemon.accent
                }

                Text {
                    text: settingsPanel.pageTitle
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: ThemeDaemon.textPrimary
                    Layout.fillWidth: true
                }

                // Reset button (on Workspace Switcher or Appearance page)
                Rectangle {
                    visible: settingsPanel.activePage === "workspace" || settingsPanel.activePage === "appearance"
                    width: resetTxt.implicitWidth + 14
                    height: 22
                    radius: 6
                    color: resetMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        id: resetTxt
                        anchors.centerIn: parent
                        text: "Reset"
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        color: ThemeDaemon.textSecondary
                    }

                    MouseArea {
                        id: resetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (settingsPanel.activePage === "appearance") {
                                CursorTrailDaemon.resetConfig();
                            } else {
                                HyprlandDaemon.resetWsConfig();
                            }
                        }
                    }
                }

                Rectangle {
                    width: 22
                    height: 22
                    radius: 6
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
                        onClicked: settingsPanel.close()
                    }
                }
            }

            // ─── PAGE: HOME (Categories) ──────────────────────────────────────
            ColumnLayout {
                visible: settingsPanel.activePage === "home"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                SectionHeader { title: "CATEGORIES" }

                CategoryCard {
                    icon: "󰍹"
                    title: "Statusbar"
                    desc: "Bar position, height, margins & appearance"
                    onClicked: settingsPanel.activePage = "statusbar"
                }

                CategoryCard {
                    icon: "󰕮"
                    title: "Widgets"
                    desc: "Customize statusbar widgets & workspace switcher"
                    onClicked: settingsPanel.activePage = "widgets"
                }

                CategoryCard {
                    icon: "󰏘"
                    title: "Appearance"
                    desc: "Cursor trail toggle, opacity, size & fade speed"
                    onClicked: settingsPanel.activePage = "appearance"
                }

                Item { Layout.fillHeight: true }
            }

            // ─── PAGE: APPEARANCE (CURSOR TRAIL) ────────────────────────────
            Flickable {
                visible: settingsPanel.activePage === "appearance"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: appearanceCol.implicitHeight
                clip: true

                ScrollBar.vertical: ScrollBar {
                    width: 4
                    policy: parent.contentHeight > parent.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle { implicitWidth: 3; radius: 2; color: ThemeDaemon.textMuted }
                    background: Item {}
                }

                ColumnLayout {
                    id: appearanceCol
                    width: parent.width - 8
                    spacing: 10

                    SectionHeader { title: "CURSOR TRAIL" }

                    ToggleRow {
                        label: "Enable Cursor Trail"
                        checked: CursorTrailDaemon.enabled
                        onToggled: CursorTrailDaemon.toggle()
                    }

                    Text {
                        Layout.fillWidth: true
                        leftPadding: 4
                        text: CursorTrailDaemon.enabled
                            ? "Trail overlay and tracker are running."
                            : "Tracker stopped (0% CPU/RAM used by cursor trail)."
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 9
                        color: ThemeDaemon.textMuted
                    }

                    StepperRow {
                        label: "Trail Opacity"
                        valueText: Math.round(CursorTrailDaemon.trailOpacity * 100) + "%"
                        onDec: CursorTrailDaemon.updateConfig({ trailOpacity: CursorTrailDaemon.trailOpacity - 0.1 })
                        onInc: CursorTrailDaemon.updateConfig({ trailOpacity: CursorTrailDaemon.trailOpacity + 0.1 })
                    }

                    StepperRow {
                        label: "Sprite Size"
                        valueText: Math.round(CursorTrailDaemon.spriteSize) + " px"
                        onDec: CursorTrailDaemon.updateConfig({ spriteSize: CursorTrailDaemon.spriteSize - 2 })
                        onInc: CursorTrailDaemon.updateConfig({ spriteSize: CursorTrailDaemon.spriteSize + 2 })
                    }

                    StepperRow {
                        label: "Fade Duration"
                        valueText: CursorTrailDaemon.fadeMs + " ms"
                        onDec: CursorTrailDaemon.updateConfig({ fadeMs: CursorTrailDaemon.fadeMs - 20 })
                        onInc: CursorTrailDaemon.updateConfig({ fadeMs: CursorTrailDaemon.fadeMs + 20 })
                    }

                    StepperRow {
                        label: "Trail Spacing"
                        valueText: CursorTrailDaemon.spacing.toFixed(1) + " px"
                        onDec: CursorTrailDaemon.updateConfig({ spacing: CursorTrailDaemon.spacing - 0.5 })
                        onInc: CursorTrailDaemon.updateConfig({ spacing: CursorTrailDaemon.spacing + 0.5 })
                    }

                    SectionHeader { title: "TRAIL COLOR" }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: trailColorCol.implicitHeight + 16
                        radius: 10
                        color: ThemeDaemon.bgPill
                        border.color: ThemeDaemon.borderSoft
                        border.width: 1

                        ColumnLayout {
                            id: trailColorCol
                            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                            spacing: 8

                            Text {
                                text: "Color"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                color: ThemeDaemon.textSecondary
                            }

                            Row {
                                spacing: 6
                                Repeater {
                                    model: settingsPanel.trailColorSwatches
                                    Rectangle {
                                        required property string modelData
                                        width: 20; height: 20; radius: 10
                                        color: modelData
                                        border.width: CursorTrailDaemon.trailColor.toString().toLowerCase() === modelData.toLowerCase() ? 2 : 1
                                        border.color: CursorTrailDaemon.trailColor.toString().toLowerCase() === modelData.toLowerCase() ? "#ffffff" : ThemeDaemon.borderSoft
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: CursorTrailDaemon.updateConfig({ trailColor: modelData })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ─── PAGE: STATUSBAR (Coming Soon) ───────────────────────────────
            Item {
                visible: settingsPanel.activePage === "statusbar"
                Layout.fillWidth: true
                Layout.fillHeight: true

                ComingSoonView {
                    anchors.centerIn: parent
                    width: parent.width
                    icon: "󰍹"
                    title: "Statusbar Settings"
                    subtitle: "Bar position, height, margins & opacity options coming soon."
                }
            }

            // ─── PAGE: COMING SOON (Generic) ─────────────────────────────────
            Item {
                visible: settingsPanel.activePage === "coming_soon"
                Layout.fillWidth: true
                Layout.fillHeight: true

                ComingSoonView {
                    anchors.centerIn: parent
                    width: parent.width
                    icon: "󰒓"
                    title: settingsPanel.comingSoonTitle
                    subtitle: "These settings are under development and coming soon."
                }
            }

            // ─── PAGE: WIDGETS LIST ──────────────────────────────────────────
            Flickable {
                visible: settingsPanel.activePage === "widgets"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: widgetsCol.implicitHeight
                clip: true

                ScrollBar.vertical: ScrollBar {
                    width: 4
                    policy: parent.contentHeight > parent.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle { implicitWidth: 3; radius: 2; color: ThemeDaemon.textMuted }
                    background: Item {}
                }

                ColumnLayout {
                    id: widgetsCol
                    width: parent.width - 8
                    spacing: 6

                    SectionHeader { title: "STATUSBAR WIDGETS" }

                    Repeater {
                        model: settingsPanel.widgetEntries

                        delegate: CategoryCard {
                            required property var modelData
                            icon: modelData.ready ? "󰖟" : "󰏫"
                            title: modelData.name
                            desc: modelData.desc
                            badge: modelData.ready ? "" : "Soon"
                            onClicked: {
                                if (modelData.id === "workspace") {
                                    settingsPanel.activePage = "workspace";
                                } else {
                                    settingsPanel.comingSoonTitle = modelData.name;
                                    settingsPanel.comingSoonReturnPage = "widgets";
                                    settingsPanel.activePage = "coming_soon";
                                }
                            }
                        }
                    }
                }
            }

            // ─── PAGE: WORKSPACE SWITCHER SETTINGS ───────────────────────────
            Flickable {
                visible: settingsPanel.activePage === "workspace"
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: bodyCol.implicitHeight
                clip: true

                ScrollBar.vertical: ScrollBar {
                    width: 4
                    policy: parent.contentHeight > parent.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle { implicitWidth: 3; radius: 2; color: ThemeDaemon.textMuted }
                    background: Item {}
                }

                ColumnLayout {
                    id: bodyCol
                    width: parent.width - 8
                    spacing: 12

                    SectionHeader { title: "INDICATOR TYPE" }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        Repeater {
                            model: settingsPanel.wsTypes

                            delegate: Rectangle {
                                id: optRow
                                required property var modelData
                                readonly property bool isActive: (settingsPanel.cfg.style || "ring") === modelData.id

                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                radius: 10
                                color: optRow.isActive
                                    ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.16)
                                    : (optMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill)
                                border.color: optRow.isActive ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                                border.width: 1

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                    spacing: 10

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: optRow.modelData.name
                                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                            font.pixelSize: 11
                                            font.weight: optRow.isActive ? Font.DemiBold : Font.Medium
                                            color: optRow.isActive ? ThemeDaemon.accent : ThemeDaemon.textPrimary
                                        }
                                        Text {
                                            text: optRow.modelData.desc
                                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                            font.pixelSize: 9
                                            color: ThemeDaemon.textMuted
                                        }
                                    }

                                    Row {
                                        spacing: 4
                                        Layout.alignment: Qt.AlignVCenter
                                        Rectangle { visible: optRow.modelData.id === "dot"; width: 14; height: 6; radius: 3; color: ThemeDaemon.accent }
                                        Rectangle { visible: optRow.modelData.id === "dot"; width: 6; height: 6; radius: 3; color: ThemeDaemon.textMuted }
                                        Rectangle { visible: optRow.modelData.id === "dot"; width: 6; height: 6; radius: 3; color: ThemeDaemon.textMuted }

                                        Rectangle {
                                            visible: optRow.modelData.id === "ring"
                                            width: 11; height: 11; radius: 5.5; color: "transparent"; border.width: 1.4; border.color: ThemeDaemon.accent
                                            Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: ThemeDaemon.accent }
                                        }
                                        Rectangle { visible: optRow.modelData.id === "ring"; width: 11; height: 11; radius: 5.5; color: "transparent"; border.width: 1.2; border.color: ThemeDaemon.textMuted }
                                        Rectangle { visible: optRow.modelData.id === "ring"; width: 11; height: 11; radius: 5.5; color: "transparent"; border.width: 1.2; border.color: ThemeDaemon.textMuted }

                                        Rectangle { visible: optRow.modelData.id === "square"; width: 14; height: 6; radius: 1.5; color: ThemeDaemon.accent }
                                        Rectangle { visible: optRow.modelData.id === "square"; width: 6; height: 6; radius: 1.5; color: ThemeDaemon.textMuted }
                                        Rectangle { visible: optRow.modelData.id === "square"; width: 6; height: 6; radius: 1.5; color: ThemeDaemon.textMuted }

                                        Text { visible: optRow.modelData.id === "number"; text: "1  2  3"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeDaemon.accent }
                                    }
                                }

                                MouseArea {
                                    id: optMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: HyprlandDaemon.updateWsConfig({ style: optRow.modelData.id })
                                }
                            }
                        }
                    }

                    SectionHeader { title: "SIZE & SPACING" }

                    StepperRow {
                        label: "Dot / Font Size"
                        valueText: (settingsPanel.cfg.dotSize || 8) + " px"
                        onDec: HyprlandDaemon.updateWsConfig({ dotSize: Math.max(6, (settingsPanel.cfg.dotSize || 8) - 1) })
                        onInc: HyprlandDaemon.updateWsConfig({ dotSize: Math.min(18, (settingsPanel.cfg.dotSize || 8) + 1) })
                    }

                    StepperRow {
                        visible: (settingsPanel.cfg.style || "ring") === "dot" || (settingsPanel.cfg.style || "ring") === "square"
                        label: "Active Width"
                        valueText: (settingsPanel.cfg.activeWidth || 22) + " px"
                        onDec: HyprlandDaemon.updateWsConfig({ activeWidth: Math.max(10, (settingsPanel.cfg.activeWidth || 22) - 2) })
                        onInc: HyprlandDaemon.updateWsConfig({ activeWidth: Math.min(40, (settingsPanel.cfg.activeWidth || 22) + 2) })
                    }

                    StepperRow {
                        visible: (settingsPanel.cfg.style || "ring") === "dot" || (settingsPanel.cfg.style || "ring") === "square"
                        label: "Active Height"
                        valueText: (settingsPanel.cfg.activeHeight || 8) + " px"
                        onDec: HyprlandDaemon.updateWsConfig({ activeHeight: Math.max(6, (settingsPanel.cfg.activeHeight || 8) - 1) })
                        onInc: HyprlandDaemon.updateWsConfig({ activeHeight: Math.min(18, (settingsPanel.cfg.activeHeight || 8) + 1) })
                    }

                    StepperRow {
                        label: "Item Spacing"
                        valueText: (settingsPanel.cfg.spacing !== undefined ? settingsPanel.cfg.spacing : 4) + " px"
                        onDec: HyprlandDaemon.updateWsConfig({ spacing: Math.max(1, (settingsPanel.cfg.spacing !== undefined ? settingsPanel.cfg.spacing : 4) - 1) })
                        onInc: HyprlandDaemon.updateWsConfig({ spacing: Math.min(14, (settingsPanel.cfg.spacing !== undefined ? settingsPanel.cfg.spacing : 4) + 1) })
                    }

                    StepperRow {
                        label: "Horizontal Margin"
                        valueText: (settingsPanel.cfg.horizontalMargin !== undefined ? settingsPanel.cfg.horizontalMargin : 7) + " px"
                        onDec: HyprlandDaemon.updateWsConfig({ horizontalMargin: Math.max(4, (settingsPanel.cfg.horizontalMargin !== undefined ? settingsPanel.cfg.horizontalMargin : 7) - 1) })
                        onInc: HyprlandDaemon.updateWsConfig({ horizontalMargin: Math.min(20, (settingsPanel.cfg.horizontalMargin !== undefined ? settingsPanel.cfg.horizontalMargin : 7) + 1) })
                    }

                    StepperRow {
                        label: "Animation Duration"
                        valueText: (settingsPanel.cfg.animDuration !== undefined ? settingsPanel.cfg.animDuration : 180) + " ms"
                        onDec: HyprlandDaemon.updateWsConfig({ animDuration: Math.max(0, (settingsPanel.cfg.animDuration !== undefined ? settingsPanel.cfg.animDuration : 180) - 30) })
                        onInc: HyprlandDaemon.updateWsConfig({ animDuration: Math.min(480, (settingsPanel.cfg.animDuration !== undefined ? settingsPanel.cfg.animDuration : 180) + 30) })
                    }

                    SectionHeader { title: "NAVIGATION & COUNT" }

                    StepperRow {
                        label: "Workspace Count"
                        valueText: String(settingsPanel.cfg.count || 6)
                        onDec: HyprlandDaemon.updateWsConfig({ count: Math.max(2, (settingsPanel.cfg.count || 6) - 1) })
                        onInc: HyprlandDaemon.updateWsConfig({ count: Math.min(10, (settingsPanel.cfg.count || 6) + 1) })
                    }

                    ToggleRow {
                        label: "Wrap Scroll Around Ends"
                        checked: settingsPanel.cfg.wrapOn !== false
                        onToggled: HyprlandDaemon.updateWsConfig({ wrapOn: !(settingsPanel.cfg.wrapOn !== false) })
                    }

                    SectionHeader { title: "COLORS" }

                    ToggleRow {
                        label: "Use Custom Colors"
                        checked: settingsPanel.cfg.customColors === true
                        onToggled: HyprlandDaemon.updateWsConfig({ customColors: !(settingsPanel.cfg.customColors === true) })
                    }

                    Rectangle {
                        visible: settingsPanel.cfg.customColors === true
                        Layout.fillWidth: true
                        Layout.preferredHeight: colorCol.implicitHeight + 16
                        radius: 10
                        color: ThemeDaemon.bgPill
                        border.color: ThemeDaemon.borderSoft
                        border.width: 1

                        ColumnLayout {
                            id: colorCol
                            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                            spacing: 8

                            Text {
                                text: "Active Color"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                color: ThemeDaemon.textSecondary
                            }

                            Row {
                                spacing: 6
                                Repeater {
                                    model: settingsPanel.colorSwatches
                                    Rectangle {
                                        required property string modelData
                                        width: 20; height: 20; radius: 10
                                        color: modelData
                                        border.width: (settingsPanel.cfg.activeColor || "#89b4fa") === modelData ? 2 : 1
                                        border.color: (settingsPanel.cfg.activeColor || "#89b4fa") === modelData ? "#ffffff" : ThemeDaemon.borderSoft
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: HyprlandDaemon.updateWsConfig({ activeColor: modelData })
                                        }
                                    }
                                }
                            }

                            Text {
                                text: "Inactive Color"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                color: ThemeDaemon.textSecondary
                            }

                            Row {
                                spacing: 6
                                Repeater {
                                    model: settingsPanel.colorSwatches
                                    Rectangle {
                                        required property string modelData
                                        width: 20; height: 20; radius: 10
                                        color: modelData
                                        border.width: (settingsPanel.cfg.inactiveColor || "#6c7086") === modelData ? 2 : 1
                                        border.color: (settingsPanel.cfg.inactiveColor || "#6c7086") === modelData ? "#ffffff" : ThemeDaemon.borderSoft
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: HyprlandDaemon.updateWsConfig({ inactiveColor: modelData })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component CategoryCard: Rectangle {
        id: catRoot
        property string icon: "󰒓"
        property string title: ""
        property string desc: ""
        property string badge: ""
        signal clicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 54
        radius: 11
        color: catMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
        border.color: catMouse.containsMouse ? ThemeDaemon.accent : ThemeDaemon.borderSoft
        border.width: 1

        Behavior on color { ColorAnimation { duration: 110 } }

        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            spacing: 10

            Rectangle {
                width: 32; height: 32; radius: 8
                color: ThemeDaemon.bgBase
                Text {
                    anchors.centerIn: parent
                    text: catRoot.icon
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: ThemeDaemon.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: catRoot.title
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: ThemeDaemon.textPrimary
                }
                Text {
                    text: catRoot.desc
                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                    font.pixelSize: 9
                    color: ThemeDaemon.textMuted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                visible: catRoot.badge.length > 0
                width: badgeTxt.implicitWidth + 12
                height: 18
                radius: 9
                color: ThemeDaemon.bgTrack
                Text {
                    id: badgeTxt
                    anchors.centerIn: parent
                    text: catRoot.badge
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 9
                    color: ThemeDaemon.textMuted
                }
            }

            Text {
                text: "›"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
                color: ThemeDaemon.textSecondary
            }
        }

        MouseArea {
            id: catMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: catRoot.clicked()
        }
    }

    component ComingSoonView: Rectangle {
        id: csRoot
        property string icon: "󰒓"
        property string title: ""
        property string subtitle: ""

        height: csCol.implicitHeight + 36
        radius: 12
        color: ThemeDaemon.bgPill

        ColumnLayout {
            id: csCol
            anchors.centerIn: parent
            width: parent.width - 32
            spacing: 8

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: csRoot.icon
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 28
                color: ThemeDaemon.accent
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Coming Soon"
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: ThemeDaemon.textPrimary
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: csRoot.subtitle
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                color: ThemeDaemon.textMuted
            }
        }
    }

    component SectionHeader: Text {
        property string title: ""
        text: title
        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
        font.pixelSize: 9
        font.weight: Font.Bold
        font.letterSpacing: 0.8
        color: ThemeDaemon.textMuted
        Layout.topMargin: 2
    }

    component StepperRow: Rectangle {
        property string label: ""
        property string valueText: ""
        signal dec()
        signal inc()

        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: 9
        color: ThemeDaemon.bgPill

        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
            spacing: 8

            Text {
                text: label
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                color: ThemeDaemon.textPrimary
                Layout.fillWidth: true
            }

            Rectangle {
                width: 22; height: 22; radius: 6
                color: decM.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgBase
                Text { anchors.centerIn: parent; text: "-"; color: ThemeDaemon.textPrimary; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                MouseArea { id: decM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dec() }
            }

            Text {
                text: valueText
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 10
                font.weight: Font.Medium
                color: ThemeDaemon.accent
                Layout.preferredWidth: 46
                horizontalAlignment: Text.AlignHCenter
            }

            Rectangle {
                width: 22; height: 22; radius: 6
                color: incM.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgBase
                Text { anchors.centerIn: parent; text: "+"; color: ThemeDaemon.textPrimary; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                MouseArea { id: incM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inc() }
            }
        }
    }

    component ToggleRow: Rectangle {
        property string label: ""
        property bool checked: false
        signal toggled()

        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: 9
        color: ThemeDaemon.bgPill

        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
            spacing: 8

            Text {
                text: label
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 11
                color: ThemeDaemon.textPrimary
                Layout.fillWidth: true
            }

            Rectangle {
                width: 36; height: 18; radius: 9
                color: checked ? ThemeDaemon.accent : ThemeDaemon.bgTrack
                Behavior on color { ColorAnimation { duration: 130 } }

                Rectangle {
                    width: 12; height: 12; radius: 6
                    anchors.verticalCenter: parent.verticalCenter
                    x: checked ? parent.width - width - 3 : 3
                    color: ThemeDaemon.bgBase
                    Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: toggled()
                }
            }
        }
    }
}
