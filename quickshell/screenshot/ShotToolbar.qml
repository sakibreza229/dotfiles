import QtQuick
import QtQuick.Layouts
import "../daemon/theme"

Item {
    id: bar

    property string mode: "shot"       // "shot" | "record" | "text" | "color"
    property string target: "region"   // "region" | "window" | "screen"
    property string phase: "select"    // "select" | "mark"
    property int delaySec: 0           // 0 | 3 | 5
    property int fps: 60               // 30 | 60
    property string markTool: "pen"    // "move" | "pen" | "hl" | "arrow" | "rect" | "oval" | "text" | "step" | "redact"
    property color markColor: ThemeDaemon.accentRed
    property bool canCapture: true
    property bool canUndo: false

    signal modeSelected(string m)
    signal targetSelected(string t)
    signal delayCycled()
    signal fpsCycled()
    signal enterMarkup()
    signal exitMarkup()
    signal markToolSelected(string t)
    signal markColorSelected(color c)
    signal undoRequested()
    signal actionRequested()
    signal closeRequested()

    readonly property bool marking: phase === "mark"
    readonly property int bodyHeight: 54

    implicitWidth: pill.width + 10 + fab.width
    implicitHeight: bodyHeight

    // Main M3 Expressive Floating Pill
    Rectangle {
        id: pill
        height: bar.bodyHeight
        width: (bar.marking ? markRow.implicitWidth : pickRow.implicitWidth) + 18
        radius: height / 2
        color: Qt.rgba(ThemeDaemon.bgBase.r, ThemeDaemon.bgBase.g, ThemeDaemon.bgBase.b, 0.94)
        border.color: ThemeDaemon.border
        border.width: 1
        clip: widthAnim.running

        Behavior on width {
            NumberAnimation { id: widthAnim; duration: 220; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent }

        // ─── Capture Mode Row ────────────────────────────────────────────────
        RowLayout {
            id: pickRow
            anchors.centerIn: parent
            spacing: 4
            visible: !bar.marking

            Repeater {
                model: [
                    { id: "shot",   icon: "󰹑", label: "Shot" },
                    { id: "record", icon: "󰑊", label: "Record" },
                    { id: "text",   icon: "󰊄", label: "Text" },
                    { id: "color",  icon: "󰌁", label: "Color" }
                ]

                delegate: Rectangle {
                    id: mBtn
                    required property var modelData
                    readonly property bool active: bar.mode === modelData.id

                    height: 38
                    width: mRow.implicitWidth + 16
                    radius: 19
                    color: active
                        ? (mBtn.modelData.id === "record" ? Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.22) : Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.22))
                        : (mMouse.containsMouse ? ThemeDaemon.bgHover : "transparent")
                    border.color: active ? (mBtn.modelData.id === "record" ? ThemeDaemon.accentRed : ThemeDaemon.accent) : "transparent"
                    border.width: active ? 1 : 0

                    RowLayout {
                        id: mRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: mBtn.modelData.icon
                            color: mBtn.active ? (mBtn.modelData.id === "record" ? ThemeDaemon.accentRed : ThemeDaemon.accent) : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                        }
                        Text {
                            text: mBtn.modelData.label
                            color: mBtn.active ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: mBtn.active ? Font.DemiBold : Font.Normal
                        }
                    }

                    MouseArea {
                        id: mMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.modeSelected(mBtn.modelData.id)
                    }
                }
            }

            Rectangle {
                visible: bar.mode === "shot" || bar.mode === "record"
                width: 1
                height: 24
                color: ThemeDaemon.borderSoft
            }

            // Target selector (Region / Window / Screen)
            Repeater {
                model: (bar.mode === "shot" || bar.mode === "record") ? [
                    { id: "region", icon: "󰩭", label: "Region" },
                    { id: "window", icon: "󰖯", label: "Window" },
                    { id: "screen", icon: "󰍹", label: "Screen" }
                ] : []

                delegate: Rectangle {
                    id: tBtn
                    required property var modelData
                    readonly property bool active: bar.target === modelData.id

                    height: 36
                    width: tRow.implicitWidth + 14
                    radius: 18
                    color: active ? ThemeDaemon.bgPill : (tMouse.containsMouse ? ThemeDaemon.bgHover : "transparent")
                    border.color: active ? ThemeDaemon.borderSoft : "transparent"
                    border.width: active ? 1 : 0

                    RowLayout {
                        id: tRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: tBtn.modelData.icon
                            color: tBtn.active ? ThemeDaemon.accent : ThemeDaemon.textMuted
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                        Text {
                            text: tBtn.modelData.label
                            color: tBtn.active ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: tBtn.active ? Font.DemiBold : Font.Normal
                        }
                    }

                    MouseArea {
                        id: tMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.targetSelected(tBtn.modelData.id)
                    }
                }
            }

            // Delay pill (0s / 3s / 5s)
            Rectangle {
                visible: bar.mode === "shot" || bar.mode === "record"
                height: 36
                width: delayRow.implicitWidth + 14
                radius: 18
                color: delayMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                border.color: bar.delaySec > 0 ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                border.width: 1

                RowLayout {
                    id: delayRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "󰔛"
                        color: bar.delaySec > 0 ? ThemeDaemon.accent : ThemeDaemon.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                    Text {
                        text: bar.delaySec + "s"
                        color: bar.delaySec > 0 ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: delayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.delayCycled()
                }
            }

            // FPS pill (30 / 60 fps in Record mode)
            Rectangle {
                visible: bar.mode === "record"
                height: 36
                width: fpsRow.implicitWidth + 14
                radius: 18
                color: fpsMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                border.color: bar.fps === 60 ? ThemeDaemon.accentRed : ThemeDaemon.borderSoft
                border.width: 1

                RowLayout {
                    id: fpsRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "󰄄"
                        color: bar.fps === 60 ? ThemeDaemon.accentRed : ThemeDaemon.textMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                    Text {
                        text: bar.fps + "fps"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: fpsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.fpsCycled()
                }
            }

            // Markup button (enters annotation mode)
            Rectangle {
                visible: bar.mode === "shot" && bar.canCapture
                height: 36
                width: markupRow.implicitWidth + 14
                radius: 18
                color: markupMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                border.color: ThemeDaemon.borderSoft
                border.width: 1

                RowLayout {
                    id: markupRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "󰏫"
                        color: ThemeDaemon.accentSecondary
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                    Text {
                        text: "Markup"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: markupMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.enterMarkup()
                }
            }

            // Close button
            Rectangle {
                width: 34
                height: 34
                radius: 17
                color: closeMouse.containsMouse ? Qt.rgba(ThemeDaemon.accentRed.r, ThemeDaemon.accentRed.g, ThemeDaemon.accentRed.b, 0.22) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    color: closeMouse.containsMouse ? ThemeDaemon.accentRed : ThemeDaemon.textSecondary
                    font.pixelSize: 12
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.closeRequested()
                }
            }
        }

        // ─── Markup Tools Row ────────────────────────────────────────────────
        RowLayout {
            id: markRow
            anchors.centerIn: parent
            spacing: 4
            visible: bar.marking

            // Back to selection
            Rectangle {
                width: 34
                height: 34
                radius: 17
                color: backMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                Text {
                    anchors.centerIn: parent
                    text: "←"
                    color: ThemeDaemon.textPrimary
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.exitMarkup()
                }
            }

            Repeater {
                model: [
                    { id: "move",   icon: "󰆾", label: "Move" },
                    { id: "pen",    icon: "󰏫", label: "Pen" },
                    { id: "hl",     icon: "󰸱", label: "Mark" },
                    { id: "arrow",  icon: "󰁜", label: "Arrow" },
                    { id: "rect",   icon: "󰝣", label: "Box" },
                    { id: "oval",   icon: "󰄰", label: "Oval" },
                    { id: "text",   icon: "󰊄", label: "Text" },
                    { id: "step",   icon: "󰎤", label: "Step" },
                    { id: "redact", icon: "󰗹", label: "Blur" }
                ]

                delegate: Rectangle {
                    id: toolBtn
                    required property var modelData
                    readonly property bool active: bar.markTool === modelData.id

                    height: 36
                    width: toolInner.implicitWidth + 12
                    radius: 18
                    color: active
                        ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.22)
                        : (toolMouse.containsMouse ? ThemeDaemon.bgHover : "transparent")
                    border.color: active ? ThemeDaemon.accent : "transparent"
                    border.width: active ? 1 : 0

                    RowLayout {
                        id: toolInner
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: toolBtn.modelData.icon
                            color: toolBtn.active ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                        Text {
                            text: toolBtn.modelData.label
                            color: toolBtn.active ? ThemeDaemon.textPrimary : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                            font.weight: toolBtn.active ? Font.DemiBold : Font.Normal
                        }
                    }

                    MouseArea {
                        id: toolMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.markToolSelected(toolBtn.modelData.id)
                    }
                }
            }

            Rectangle {
                width: 1
                height: 24
                color: ThemeDaemon.borderSoft
            }

            // Color swatches
            Repeater {
                model: [
                    ThemeDaemon.accentRed,
                    ThemeDaemon.accentYellow,
                    ThemeDaemon.accentGreen,
                    ThemeDaemon.accent,
                    "#ffffff"
                ]

                delegate: Rectangle {
                    id: sw
                    required property color modelData
                    readonly property bool selected: bar.markColor.toString().toLowerCase() === modelData.toString().toLowerCase()

                    width: 18
                    height: 18
                    radius: 9
                    color: modelData
                    border.color: selected ? "#ffffff" : ThemeDaemon.bgBase
                    border.width: selected ? 2.5 : 1.5
                    scale: selected ? 1.15 : 1.0

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.markColorSelected(sw.modelData)
                    }
                }
            }

            // Undo button
            Rectangle {
                width: 34
                height: 34
                radius: 17
                opacity: bar.canUndo ? 1.0 : 0.35
                color: undoMouse.containsMouse && bar.canUndo ? ThemeDaemon.bgHover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "󰕌"
                    color: ThemeDaemon.textPrimary
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 14
                }

                MouseArea {
                    id: undoMouse
                    anchors.fill: parent
                    enabled: bar.canUndo
                    hoverEnabled: true
                    cursorShape: bar.canUndo ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: bar.undoRequested()
                }
            }
        }
    }

    // Detached Action FAB (LucidShot style)
    Rectangle {
        id: fab
        anchors.left: pill.right
        anchors.leftMargin: 10
        anchors.verticalCenter: pill.verticalCenter
        height: bar.bodyHeight
        width: fabRow.implicitWidth + 28
        radius: height / 2
        color: {
            if (bar.mode === "record") {
                return fabMouse.containsMouse ? Qt.lighter(ThemeDaemon.accentRed, 1.08) : ThemeDaemon.accentRed;
            }
            return fabMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.08) : ThemeDaemon.accent;
        }
        opacity: (bar.canCapture || bar.mode === "color") ? 1.0 : 0.5

        Behavior on color { ColorAnimation { duration: 120 } }

        RowLayout {
            id: fabRow
            anchors.centerIn: parent
            spacing: 6

            Text {
                text: bar.mode === "record" ? "●" : (bar.mode === "text" ? "󰊄" : (bar.mode === "color" ? "󰌁" : "✓"))
                color: ThemeDaemon.textOnAccent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                font.weight: Font.Bold
            }

            Text {
                text: bar.mode === "record" ? "Record" : (bar.mode === "text" ? "Extract" : (bar.mode === "color" ? "Pick" : "Capture"))
                color: ThemeDaemon.textOnAccent
                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }

        MouseArea {
            id: fabMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bar.actionRequested()
        }
    }
}
