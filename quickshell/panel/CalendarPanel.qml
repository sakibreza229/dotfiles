import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../daemon/theme"

PanelWindow {
    id: calPanel

    property bool isOpen: false
    property var screenRef: null

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth() // 0-11
    property string selectedDateKey: formatDateKey(new Date())
    property var todosByDate: ({})

    screen: screenRef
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

    function pad2(n) {
        return (n < 10 ? "0" : "") + n;
    }

    function formatDateKey(d) {
        return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
    }

    function open() {
        var now = new Date();
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
        selectedDateKey = formatDateKey(now);
        isOpen = true;
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function prevMonth() {
        if (viewMonth === 0) {
            viewMonth = 11;
            viewYear -= 1;
        } else {
            viewMonth -= 1;
        }
    }

    function nextMonth() {
        if (viewMonth === 11) {
            viewMonth = 0;
            viewYear += 1;
        } else {
            viewMonth += 1;
        }
    }

    function goToday() {
        var now = new Date();
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
        selectedDateKey = formatDateKey(now);
    }

    function saveTodos() {
        var b64 = Qt.btoa(unescape(encodeURIComponent(JSON.stringify(todosByDate))));
        Quickshell.execDetached([
            "sh", "-c",
            "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' '" + b64 + "' | base64 -d > \"$HOME/.cache/quickshell/todos.json\""
        ]);
    }

    function addTodo(text) {
        var t = text.trim();
        if (t.length === 0) return;
        var copy = Object.assign({}, todosByDate);
        var list = (copy[selectedDateKey] || []).slice();
        list.push({ id: Date.now() + "-" + Math.random(), text: t, done: false });
        copy[selectedDateKey] = list;
        todosByDate = copy;
        saveTodos();
    }

    function toggleTodo(index) {
        var list = (todosByDate[selectedDateKey] || []).slice();
        if (index < 0 || index >= list.length) return;
        list[index] = { id: list[index].id, text: list[index].text, done: !list[index].done };
        var copy = Object.assign({}, todosByDate);
        copy[selectedDateKey] = list;
        todosByDate = copy;
        saveTodos();
    }

    function removeTodo(index) {
        var list = (todosByDate[selectedDateKey] || []).slice();
        if (index < 0 || index >= list.length) return;
        list.splice(index, 1);
        var copy = Object.assign({}, todosByDate);
        if (list.length === 0) delete copy[selectedDateKey];
        else copy[selectedDateKey] = list;
        todosByDate = copy;
        saveTodos();
    }

    Process {
        id: loadTodosProc
        command: ["sh", "-c", "cat \"$HOME/.cache/quickshell/todos.json\" 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text.trim());
                    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
                        calPanel.todosByDate = parsed;
                    }
                } catch (e) {}
            }
        }
    }

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    readonly property string todayKey: formatDateKey(new Date())

    readonly property var calendarCells: {
        var firstDay = new Date(viewYear, viewMonth, 1).getDay(); // 0=Sun
        var daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        var daysInPrev = new Date(viewYear, viewMonth, 0).getDate();
        var cells = [];

        for (var p = firstDay - 1; p >= 0; p--) {
            var pd = new Date(viewYear, viewMonth - 1, daysInPrev - p);
            cells.push({
                day: pd.getDate(),
                inMonth: false,
                key: formatDateKey(pd)
            });
        }
        for (var d = 1; d <= daysInMonth; d++) {
            var cur = new Date(viewYear, viewMonth, d);
            cells.push({
                day: d,
                inMonth: true,
                key: formatDateKey(cur)
            });
        }
        var rem = 42 - cells.length;
        for (var n = 1; n <= rem; n++) {
            var nd = new Date(viewYear, viewMonth + 1, n);
            cells.push({
                day: nd.getDate(),
                inMonth: false,
                key: formatDateKey(nd)
            });
        }
        return cells;
    }

    readonly property var currentTodos: todosByDate[selectedDateKey] || []

    readonly property string selectedLabel: {
        if (selectedDateKey === todayKey) return "Today";
        var parts = selectedDateKey.split("-");
        if (parts.length !== 3) return selectedDateKey;
        var m = parseInt(parts[1]) - 1;
        return (monthNames[m] ? monthNames[m].substring(0, 3) : "") + " " + parseInt(parts[2]);
    }

    MouseArea {
        anchors.fill: parent
        enabled: calPanel.isOpen
        onClicked: calPanel.close()
    }

    Rectangle {
        id: card
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 6
        width: 580
        height: 332
        radius: 16
        color: ThemeDaemon.bgElevated
        border.color: ThemeDaemon.border
        border.width: 1

        opacity: calPanel.isOpen ? 1.0 : 0.0
        scale: calPanel.isOpen ? 1.0 : 0.96
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: calPanel.close()

        MouseArea {
            anchors.fill: parent
            z: -1
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16

            // ─── Left: Month Calendar ─────────────────────────────────────────
            ColumnLayout {
                Layout.preferredWidth: 266
                Layout.fillHeight: true
                spacing: 8

                // Month Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: calPanel.monthNames[calPanel.viewMonth] + " " + calPanel.viewYear
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: ThemeDaemon.textPrimary
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        width: 44
                        height: 22
                        radius: 6
                        color: todayBtnMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        Text {
                            anchors.centerIn: parent
                            text: "Today"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 9
                            font.weight: Font.Medium
                            color: ThemeDaemon.accent
                        }
                        MouseArea {
                            id: todayBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: calPanel.goToday()
                        }
                    }

                    Rectangle {
                        width: 22
                        height: 22
                        radius: 6
                        color: prevMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        Text {
                            anchors.centerIn: parent
                            text: "‹"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            color: ThemeDaemon.textPrimary
                        }
                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: calPanel.prevMonth()
                        }
                    }

                    Rectangle {
                        width: 22
                        height: 22
                        radius: 6
                        color: nextMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                        Text {
                            anchors.centerIn: parent
                            text: "›"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            color: ThemeDaemon.textPrimary
                        }
                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: calPanel.nextMonth()
                        }
                    }
                }

                // Weekday Labels
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2

                    Repeater {
                        model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: ThemeDaemon.textMuted
                        }
                    }
                }

                // 7x6 Days Grid
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7
                    rowSpacing: 3
                    columnSpacing: 2

                    Repeater {
                        model: calPanel.calendarCells

                        Rectangle {
                            id: dayCell
                            required property var modelData
                            readonly property bool isToday: modelData.key === calPanel.todayKey
                            readonly property bool isSelected: modelData.key === calPanel.selectedDateKey
                            readonly property bool hasPending: {
                                var list = calPanel.todosByDate[modelData.key];
                                if (!list || list.length === 0) return false;
                                for (var i = 0; i < list.length; i++) {
                                    if (!list[i].done) return true;
                                }
                                return false;
                            }

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 8
                            color: isToday
                                ? ThemeDaemon.accent
                                : (isSelected ? Qt.rgba(ThemeDaemon.accent.r, ThemeDaemon.accent.g, ThemeDaemon.accent.b, 0.2)
                                              : (dayMouse.containsMouse ? ThemeDaemon.bgHover : "transparent"))
                            border.color: (isSelected && !isToday) ? ThemeDaemon.accent : "transparent"
                            border.width: (isSelected && !isToday) ? 1 : 0

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: dayCell.hasPending ? -2 : 0
                                text: dayCell.modelData.day
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: (dayCell.isToday || dayCell.isSelected) ? Font.Bold : Font.Normal
                                color: dayCell.isToday
                                    ? ThemeDaemon.bgBase
                                    : (dayCell.modelData.inMonth ? ThemeDaemon.textPrimary : ThemeDaemon.textMuted)
                            }

                            Rectangle {
                                visible: dayCell.hasPending
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 4
                                height: 4
                                radius: 2
                                color: dayCell.isToday ? ThemeDaemon.bgBase : ThemeDaemon.accent
                            }

                            MouseArea {
                                id: dayMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calPanel.selectedDateKey = dayCell.modelData.key
                            }
                        }
                    }
                }
            }

            // Vertical Divider
            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: ThemeDaemon.borderSoft
            }

            // ─── Right: To-Do List ────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "To-Do • " + calPanel.selectedLabel
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: ThemeDaemon.textPrimary
                        Layout.fillWidth: true
                    }

                    Text {
                        text: calPanel.currentTodos.length + " tasks"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        color: ThemeDaemon.textMuted
                    }
                }

                // Add Task Input
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        height: 32
                        radius: 8
                        color: ThemeDaemon.bgPill
                        border.color: todoInput.activeFocus ? ThemeDaemon.accent : ThemeDaemon.borderSoft
                        border.width: 1

                        TextInput {
                            id: todoInput
                            anchors {
                                fill: parent
                                leftMargin: 10
                                rightMargin: 10
                            }
                            verticalAlignment: TextInput.AlignVCenter
                            color: ThemeDaemon.textPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            clip: true
                            onAccepted: {
                                calPanel.addTodo(text);
                                text = "";
                            }

                            Text {
                                visible: parent.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Add a task..."
                                color: ThemeDaemon.textMuted
                                font: parent.font
                            }
                        }
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 8
                        color: addTodoMouse.containsMouse ? Qt.lighter(ThemeDaemon.accent, 1.1) : ThemeDaemon.accent

                        Text {
                            anchors.centerIn: parent
                            text: "󰐕"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            color: ThemeDaemon.textOnAccent
                        }

                        MouseArea {
                            id: addTodoMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                calPanel.addTodo(todoInput.text);
                                todoInput.text = "";
                            }
                        }
                    }
                }

                // Empty State
                Item {
                    visible: calPanel.currentTodos.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.centerIn: parent
                        text: "No tasks for " + calPanel.selectedLabel
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        color: ThemeDaemon.textMuted
                    }
                }

                // Task List
                ListView {
                    id: todoList
                    visible: calPanel.currentTodos.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 5
                    model: calPanel.currentTodos

                    ScrollBar.vertical: ScrollBar {
                        width: 4
                        policy: todoList.contentHeight > todoList.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                        contentItem: Rectangle {
                            implicitWidth: 3
                            radius: 2
                            color: ThemeDaemon.textMuted
                        }
                        background: Item {}
                    }

                    delegate: Rectangle {
                        id: todoRow
                        required property var modelData
                        required property int index

                        width: todoList.width - 6
                        height: 34
                        radius: 8
                        color: todoRowMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill

                        Behavior on color { ColorAnimation { duration: 100 } }

                        MouseArea {
                            id: todoRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: calPanel.toggleTodo(todoRow.index)
                        }

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: 10
                                rightMargin: 8
                            }
                            spacing: 8

                            // Checkbox
                            Rectangle {
                                width: 16
                                height: 16
                                radius: 4
                                color: todoRow.modelData.done ? ThemeDaemon.accent : "transparent"
                                border.color: todoRow.modelData.done ? ThemeDaemon.accent : ThemeDaemon.textMuted
                                border.width: 1

                                Text {
                                    visible: todoRow.modelData.done
                                    anchors.centerIn: parent
                                    text: "✓"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: ThemeDaemon.textOnAccent
                                }
                            }

                            Text {
                                text: todoRow.modelData.text
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.strikeout: todoRow.modelData.done
                                color: todoRow.modelData.done ? ThemeDaemon.textMuted : ThemeDaemon.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            // Delete button
                            Rectangle {
                                visible: todoRowMouse.containsMouse || delMouse.containsMouse
                                width: 20
                                height: 20
                                radius: 5
                                z: 2
                                color: delMouse.containsMouse ? ThemeDaemon.accentRed : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰅖"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    color: delMouse.containsMouse ? "#ffffff" : ThemeDaemon.textMuted
                                }

                                MouseArea {
                                    id: delMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        mouse.accepted = true;
                                        calPanel.removeTodo(todoRow.index);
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
