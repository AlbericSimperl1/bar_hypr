// CalendarPanel.qml - kalender (linkerklik op de datum) en actieve reminders (rechterklik).
// Eén panel met twee weergaven: BarState.activePanel is "calendar" of "reminders".
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

TuiPanel {
    id: root

    readonly property bool cal: BarState.activePanel !== "reminders"
    mode: cal ? "cal" : "rem"

    readonly property var loc: Qt.locale(Config.dateLocale)
    readonly property string today: Reminders.key(Reminders.now)
    property int year: 2026
    property int month: 0
    property string sel: today
    property bool adding: false
    property string slot: "uur"   // uur, ochtend, middag, avond of dag
    property var draftNotify: []

    function pick(k) {
        const d = Reminders.parse(k);
        year = d.getFullYear();
        month = d.getMonth();
        sel = k;
        adding = false;
    }
    function shiftMonth(n) {
        const d = new Date(year, month + n, 1);
        year = d.getFullYear();
        month = d.getMonth();
    }
    function startAdd() {
        titleField.text = "";
        timeField.text = "09:00";
        slot = "uur";
        draftNotify = ["1d", "at"];
        adding = true;
        titleField.forceActiveFocus();
    }
    function save() {
        Reminders.add(sel, slot === "uur" ? timeField.text : "", titleField.text.trim() || "reminder", draftNotify, slot === "uur" || slot === "dag" ? "" : slot);
        adding = false;
        forceActiveFocus();
    }

    onVisibleChanged: {
        if (!visible)
            return;
        pick(Reminders.focusDate || today);
        Reminders.focusDate = "";
    }
    onEscaped: adding = false

    readonly property var marked: {
        const m = {};
        Reminders.items.forEach(r => m[r.date] = true);
        return m;
    }
    readonly property var cells: {
        const first = new Date(year, month, 1);
        const off = (first.getDay() + 6) % 7;   // week begint op maandag
        const len = new Date(year, month + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < Math.ceil((off + len) / 7) * 7; i++) {
            const d = new Date(year, month, 1 - off + i);
            out.push({
                k: Reminders.key(d),
                n: d.getDate(),
                inMonth: d.getMonth() === month,
                weekend: d.getDay() === 0 || d.getDay() === 6
            });
        }
        return out;
    }
    readonly property var dayItems: Reminders.items.filter(r => r.date === sel)
    readonly property var groups: {
        const names = ["vandaag", "morgen", "deze week", "later"];
        const g = [[], [], [], []];
        Reminders.items.forEach(r => {
            const n = Reminders.daysUntil(r.date);
            g[n <= 0 ? 0 : n === 1 ? 1 : n <= 7 ? 2 : 3].push(r);
        });
        return names.map((label, i) => ({
                    label: label,
                    items: g[i]
                })).filter(x => x.items.length > 0);
    }

    component Small: Text {
        color: Tui.dim
        font.family: Tui.family
        font.pixelSize: 13
    }
    component Field: TextField {
        Layout.preferredHeight: 30
        padding: 0
        leftPadding: 8
        color: Tui.text
        placeholderTextColor: "#80babbbb"
        font.family: Tui.family
        font.pixelSize: Tui.size
        selectByMouse: true
        background: Rectangle {
            color: parent.activeFocus ? "#24ffffff" : "#18ffffff"
            radius: 3
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Tui.rule
            }
        }
    }

    header: RowLayout {
        Layout.fillWidth: true
        spacing: 4

        SChip {
            visible: root.cal
            label: "‹"
            onActivated: root.shiftMonth(-1)
        }
        Text {
            visible: root.cal
            Layout.preferredWidth: 150
            horizontalAlignment: Text.AlignHCenter
            text: root.loc.monthName(root.month, Locale.LongFormat).toLowerCase() + " " + root.year
            color: Tui.text
            font.family: Tui.family
            font.pixelSize: Tui.size
            font.bold: true
        }
        SChip {
            visible: root.cal
            label: "›"
            onActivated: root.shiftMonth(1)
        }
        Text {
            visible: !root.cal
            Layout.leftMargin: 6
            text: "reminders"
            color: Tui.text
            font.family: Tui.family
            font.pixelSize: Tui.size
            font.bold: true
        }
        Small {
            visible: !root.cal
            Layout.leftMargin: 6
            text: Reminders.items.length + " actief"
            font.pixelSize: 14
        }
        Item {
            Layout.fillWidth: true
        }
        TuiTabs {
            model: [
                {
                    key: "calendar",
                    label: "cal"
                },
                {
                    key: "reminders",
                    label: "rem"
                }
            ]
            current: BarState.activePanel
            onPicked: key => {
                root.adding = false;
                BarState.activePanel = key;
            }
        }
    }

    // ── KALENDER ──
    ColumnLayout {
        visible: root.cal
        Layout.fillWidth: true
        spacing: 8

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            columnSpacing: 2
            rowSpacing: 2

            Repeater {
                model: 7
                delegate: Small {
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loc.dayName((index + 1) % 7, Locale.ShortFormat).replace(/\./g, "").toLowerCase()
                    color: index > 4 ? "#9a9ca1" : Tui.dim
                }
            }

            Repeater {
                model: root.cells
                delegate: Rectangle {
                    id: cell
                    required property var modelData
                    readonly property bool isSel: modelData.k === root.sel
                    readonly property bool isToday: modelData.k === root.today
                    readonly property bool tuiStop: true
                    function activate() {
                        root.pick(modelData.k);
                    }

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 34
                    radius: 3
                    color: isSel ? Tui.selBg : (cellMa.containsMouse ? "#14ffffff" : "transparent")
                    border.width: (isToday && !isSel) || Tui.isCursor(cell) ? 1 : 0
                    border.color: Tui.isCursor(cell) ? Tui.accent : Tui.text

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        text: cell.modelData.n
                        color: cell.isSel ? Tui.selText : !cell.modelData.inMonth ? "#52d4d6db" : cell.modelData.weekend ? "#9a9ca1" : Tui.text
                        font.family: Tui.family
                        font.pixelSize: Tui.size
                        font.bold: cell.isSel || cell.isToday
                    }
                    Rectangle {
                        visible: !!root.marked[cell.modelData.k]
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        width: 4
                        height: 4
                        radius: 2
                        color: cell.isSel ? Tui.selText : Config.accentColor
                    }
                    MouseArea {
                        id: cellMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cell.activate()
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Tui.rule
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Text {
                Layout.fillWidth: true
                text: {
                    const d = Reminders.parse(root.sel);
                    return (root.loc.dayName(d.getDay(), Locale.LongFormat) + " " + d.getDate() + " " + root.loc.monthName(d.getMonth(), Locale.LongFormat)).toLowerCase();
                }
                color: Tui.text
                font.family: Tui.family
                font.pixelSize: Tui.size
                font.bold: true
            }
            SChip {
                visible: !root.adding
                label: "+ reminder"
                onActivated: root.startAdd()
            }
        }

        Small {
            visible: root.dayItems.length === 0 && !root.adding
            Layout.leftMargin: 4
            text: "niets gepland op deze dag"
            font.pixelSize: 14
        }

        Repeater {
            model: root.dayItems
            delegate: ReminderRow {
                required property var modelData
                lead: modelData.time || modelData.part || "hele dag"
                title: modelData.title
                sub: "  " + Reminders.scheduleLabel(modelData)
                onDone: Reminders.complete(modelData.id)
            }
        }

        // ── nieuwe reminder ──
        Rectangle {
            visible: root.adding
            Layout.fillWidth: true
            implicitHeight: form.implicitHeight + 24
            color: "transparent"
            radius: 3
            border.width: 1
            border.color: Tui.rule

            ColumnLayout {
                id: form
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                Small {
                    text: "wat"
                }
                Field {
                    id: titleField
                    Layout.fillWidth: true
                    placeholderText: "bv. tandarts bellen"
                }

                Small {
                    Layout.topMargin: 2
                    text: "tijd"
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: [
                            {
                                key: "uur",
                                label: "uur"
                            },
                            {
                                key: "ochtend",
                                label: "ochtend"
                            },
                            {
                                key: "middag",
                                label: "middag"
                            },
                            {
                                key: "avond",
                                label: "avond"
                            },
                            {
                                key: "dag",
                                label: "hele dag"
                            }
                        ]
                        delegate: SChip {
                            required property var modelData
                            label: modelData.label
                            sel: root.slot === modelData.key
                            onActivated: root.slot = modelData.key
                        }
                    }
                }
                Field {
                    id: timeField
                    visible: root.slot === "uur"
                    Layout.preferredWidth: 90
                    inputMethodHints: Qt.ImhTime
                    validator: RegularExpressionValidator {
                        regularExpression: /^([01]?\d|2[0-3]):[0-5]\d$/
                    }
                }

                Small {
                    Layout.topMargin: 2
                    text: "herinner me"
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: Reminders.notifyOptions
                        delegate: SChip {
                            required property var modelData
                            label: modelData.label
                            sel: root.draftNotify.indexOf(modelData.key) >= 0
                            onActivated: root.draftNotify = sel ? root.draftNotify.filter(k => k !== modelData.key) : root.draftNotify.concat([modelData.key])
                        }
                    }
                }

                Small {
                    Layout.topMargin: 2
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "verdwijnt vanzelf als je hem afvinkt of als de dag voorbij is"
                }

                RowLayout {
                    Layout.topMargin: 4
                    Layout.fillWidth: true
                    spacing: 6
                    Item {
                        Layout.fillWidth: true
                    }
                    SChip {
                        label: "annuleer"
                        onActivated: root.adding = false
                    }
                    SChip {
                        label: "opslaan"
                        sel: true
                        enabled: root.slot !== "uur" || timeField.acceptableInput
                        opacity: enabled ? 1 : 0.4
                        onActivated: root.save()
                    }
                }
            }
        }
    }

    // ── REMINDERS ──
    ColumnLayout {
        visible: !root.cal
        Layout.fillWidth: true
        spacing: 8

        Small {
            visible: Reminders.items.length === 0
            Layout.leftMargin: 4
            text: "geen actieve reminders"
            font.pixelSize: 14
        }

        Repeater {
            model: root.groups
            delegate: ColumnLayout {
                id: group
                required property var modelData
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Small {
                        text: group.modelData.label
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Tui.rule
                    }
                }

                Repeater {
                    model: group.modelData.items
                    delegate: ReminderRow {
                        required property var modelData
                        readonly property int days: Reminders.daysUntil(modelData.date)
                        title: modelData.title
                        sub: Reminders.whenLabel(modelData) + "     " + Reminders.scheduleLabel(modelData)
                        rel: days <= 0 ? (modelData.time || modelData.part || "vandaag") : days === 1 ? "morgen" : "over " + days + "d"
                        relColor: days <= 0 ? Config.accentColor : Tui.dim
                        hint: "in kalender"
                        onDone: Reminders.complete(modelData.id)
                        onOpened: {
                            root.pick(modelData.date);
                            BarState.activePanel = "calendar";
                        }
                    }
                }
            }
        }
    }
}
