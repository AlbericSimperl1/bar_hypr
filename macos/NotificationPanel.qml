// NotificationPanel.qml - meldingen per app, nieuwste eerst; klik klapt een melding uit, niet storen in de kop
import QtQuick
import QtQuick.Layouts

TuiPanel {
    id: root

    // [{ app, items }] in volgorde van de nieuwste melding per app
    readonly property var groups: {
        const out = [];
        const byApp = {};
        Notifications.history.forEach(n => {
            const app = n.appName || "system";
            if (!byApp[app]) {
                byApp[app] = {
                    app: app,
                    items: []
                };
                out.push(byApp[app]);
            }
            byApp[app].items.push(n);
        });
        return out;
    }

    // 14.28 vandaag, anders de dag
    function stamp(t) {
        const d = new Date(t);
        const now = new Date(Notifications.now);
        if (d.toDateString() === now.toDateString())
            return Qt.formatDateTime(d, "HH.mm");
        return d.toLocaleDateString(Qt.locale(Config.dateLocale), "d MMM").toLowerCase();
    }

    header: TuiHeader {
        title: "notifications" + (Notifications.history.length > 0 ? " · " + Notifications.history.length : "")
        detail: "do not disturb"
        hasSwitch: true
        checked: Notifications.dndEnabled
        onToggled: Notifications.toggleDnd()
    }

    buttons: [
        TuiAction {
            visible: Notifications.history.length > 0
            key: "c"
            text: "clear all"
            font.pixelSize: Tui.statusSize
            onClicked: Notifications.clearAll()
        }
    ]

    TuiLine {
        visible: Notifications.history.length === 0
        numbered: false
        selectable: false
        text: "no notifications"
        textColor: Tui.dim
    }

    Repeater {
        model: root.groups

        delegate: TuiPane {
            id: group
            required property var modelData
            title: modelData.app + " · " + modelData.items.length

            Repeater {
                model: group.modelData.items

                delegate: Item {
                    id: card
                    required property var modelData
                    readonly property var n: modelData
                    readonly property bool tuiStop: true
                    readonly property bool expanded: Notifications.expandedKey === n.key
                    readonly property bool selected: visible && (Tui.keys ? Tui.cursor === card : cardHover.hovered)
                    readonly property string hint: expanded ? "collapse" : "expand"
                    readonly property color fg: selected ? Tui.selText : Tui.text
                    readonly property color fgDim: selected ? "#3a3a3c" : Tui.dim

                    Layout.fillWidth: true
                    implicitHeight: col.implicitHeight

                    onSelectedChanged: {
                        if (selected)
                            Tui.cursor = card;
                        else if (Tui.cursor === card && !Tui.keys)
                            Tui.cursor = null;
                    }

                    function rowActions() {
                        return Tui.actionsIn([cardActions]);
                    }
                    function activate() {
                        Notifications.toggleExpand(n.key);
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: card.selected
                        radius: 6
                        color: Tui.selBg
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                Notifications.invokeDefault(card.n.key);
                            else
                                Notifications.toggleExpand(card.n.key);
                        }
                    }

                    HoverHandler {
                        id: cardHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    ColumnLayout {
                        id: col
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Tui.lineH
                            spacing: 12

                            Text {
                                Layout.preferredWidth: 56
                                horizontalAlignment: Text.AlignRight
                                text: root.stamp(card.n.time)
                                color: card.fgDim
                                font.family: Tui.family
                                font.pixelSize: Tui.size
                            }
                            Text {
                                Layout.maximumWidth: card.width * 0.4
                                text: card.n.summary
                                elide: Text.ElideRight
                                color: card.selected ? Tui.selText : (card.n.urgency === 2 ? Tui.danger : Tui.text)
                                font.family: Tui.family
                                font.pixelSize: Tui.size
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: !card.expanded
                                text: card.n.body.replace(/\s+/g, " ")
                                elide: Text.ElideRight
                                color: card.fgDim
                                font.family: Tui.family
                                font.pixelSize: Tui.size
                            }
                            Item {
                                visible: card.expanded
                                Layout.fillWidth: true
                            }

                            RowLayout {
                                id: cardActions
                                visible: card.selected
                                spacing: 12

                                Repeater {
                                    model: card.n.actions ? card.n.actions : []
                                    delegate: TuiAction {
                                        required property var modelData
                                        visible: modelData.text !== ""
                                        text: modelData.text
                                        onClicked: Notifications.invoke(card.n.key, modelData.identifier)
                                    }
                                }
                                TuiAction {
                                    text: "dismiss"
                                    onClicked: Notifications.remove(card.n.key)
                                }
                            }
                        }

                        // uitgeklapt: de hele tekst
                        Text {
                            visible: card.expanded && card.n.body !== ""
                            Layout.fillWidth: true
                            Layout.leftMargin: 68
                            Layout.bottomMargin: 6
                            text: card.n.body
                            wrapMode: Text.Wrap
                            color: card.fg
                            font.family: Tui.family
                            font.pixelSize: Tui.size
                        }
                    }
                }
            }
        }
    }
}
