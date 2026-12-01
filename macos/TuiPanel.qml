// TuiPanel.qml - opbouw van een panel: vaste kop (optioneel), scrollbare panes en knoppen onderaan
import QtQuick
import QtQuick.Layouts

Item {
    id: panel

    default property alias content: body.data
    property alias header: head.data
    property alias side: sideCol.data
    property alias buttons: btns.data
    signal escaped                // esc in een invoerveld

    onVisibleChanged: {
        Tui.reset();
        if (visible)
            forceActiveFocus();
    }

    Keys.onPressed: event => {
        const k = event.key;
        const confirm = k === Qt.Key_Return || k === Qt.Key_Enter;
        event.accepted = true;
        if (!panel.activeFocus) {
            // een veld heeft de focus: pijltjes en typen blijven daar, enter en esc gaan eruit
            event.accepted = confirm || k === Qt.Key_Escape;
            if (event.accepted)
                panel.forceActiveFocus();
            if (k === Qt.Key_Escape)
                panel.escaped();
        } else if (k === Qt.Key_Down || k === Qt.Key_Up) {
            Tui.step(panel, k === Qt.Key_Down ? 1 : -1);
            panel.reveal();
        } else if (k === Qt.Key_Left || k === Qt.Key_Right) {
            Tui.sideways(panel, k === Qt.Key_Right ? 1 : -1);
            panel.reveal();
        } else if (confirm) {
            Tui.enter();
        } else if (k === Qt.Key_Escape) {
            BarState.close();
        } else {
            // sneltoetsen: knoppen onderaan en regels met een key
            const hit = event.modifiers === Qt.NoModifier && event.text !== "" && Tui.stopsIn(panel, []).find(b => b.key && b.key === event.text);
            event.accepted = !!hit;
            if (hit)
                hit.activate();
        }
    }

    // tabs boven de lijst scrollen zo naar boven, knoppen eronder naar beneden
    function reveal() {
        const c = Tui.current;
        if (!c)
            return;
        const y = c.mapToItem(flick.contentItem, 0, 0).y;
        const fit = Math.min(y, Math.max(flick.contentY, y + c.height - flick.height));
        flick.contentY = Math.max(0, Math.min(fit, flick.contentHeight - flick.height));
    }

    // scrollen schuift regels onder een stilstaande muis door: alleen echte beweging telt
    HoverHandler {
        property real lastX: -1
        property real lastY: -1
        onPointChanged: {
            const p = point.scenePosition;
            if (lastX >= 0 && (p.x !== lastX || p.y !== lastY))
                Tui.keys = false;
            lastX = p.x;
            lastY = p.y;
        }
    }

    readonly property bool hasButtons: Array.from(btns.children).some(b => b.visible)
    readonly property real neededHeight: (head.visible ? head.implicitHeight + main.spacing : 0) + body.implicitHeight + main.spacing + (hasButtons ? Tui.lineH : 0)

    ColumnLayout {
        id: main
        anchors.fill: parent
        spacing: 4

        ColumnLayout {
            id: head
            visible: children.length > 0
            Layout.fillWidth: true
            spacing: 0
        }

        RowLayout {
            spacing: 10

            ColumnLayout {
                id: sideCol
                visible: children.length > 0
                Layout.preferredWidth: 210
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 2
            }

            Rectangle {
                visible: sideCol.visible
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: "#1affffff"
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: body.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: body
                    width: flick.width
                    spacing: 4
                }

                Rectangle {
                    visible: flick.contentHeight > flick.height + 1
                    parent: flick
                    x: flick.width - 3
                    y: flick.visibleArea.yPosition * flick.height
                    width: 3
                    height: Math.max(24, flick.visibleArea.heightRatio * flick.height)
                    radius: 1.5
                    color: Tui.rule
                }
            }
        }

        // knoppen rechtsonder, op het glas (geen statusregel meer)
        RowLayout {
            id: btns
            objectName: "tuiButtons"
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 8
            Layout.preferredHeight: panel.hasButtons ? Tui.lineH : 0
            Layout.fillHeight: false
            spacing: 16
        }
    }
}
