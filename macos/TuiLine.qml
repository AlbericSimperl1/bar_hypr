// TuiLine.qml - één regel: nummer, tekst, detail, en onder de muis (of als hij actief is) een witte balk met acties
import QtQuick
import QtQuick.Layouts

Item {
    id: line

    property string number: ""
    property bool numbered: true
    property string text
    property string detail
    property string hint          // wat een klik op de regel doet
    property string icon          // lijnicoon voor de tekst
    property string key           // sneltoets in het panel
    property bool hasSwitch: false  // schakelaar rechts; een klik op de regel zet hem om
    property bool checked: false
    property color selColor: Tui.selBg      // kleur van de balk (rood bij afsluiten)
    property color selTextColor: Tui.selText
    property color textColor: Tui.text
    property color detailColor: Tui.dim
    property bool current: false  // wat nu in gebruik is: bolletje en vet
    property bool active: false   // gekozen, zoals de sectie in de zijbalk: blijft wit
    property bool selectable: true
    readonly property bool selected: selectable && visible && (Tui.keys ? Tui.cursor === line : hover.hovered)
    readonly property bool tuiStop: selectable
    readonly property bool lit: selected || active

    default property alias actions: acts.data
    property alias trailing: trail.data

    signal clicked

    Layout.fillWidth: true
    implicitHeight: Tui.lineH

    onSelectedChanged: {
        if (selected)
            Tui.cursor = line;
        else if (Tui.cursor === line && !Tui.keys)
            Tui.cursor = null;
    }

    function rowActions() {
        return Tui.actionsIn([acts, trail]);
    }
    // zonder klikactie doet enter de eerste actie, die heeft de muis ook als enige
    function activate() {
        const a = rowActions();
        if (hint)
            clicked();
        else if (a.length > 0)
            a[0].activate();
    }

    Rectangle {
        anchors.fill: parent
        visible: line.lit
        radius: 6
        color: line.selColor
    }

    MouseArea {
        anchors.fill: parent
        enabled: line.selectable
        onClicked: line.clicked()
    }

    HoverHandler {
        id: hover
        enabled: line.selectable
        cursorShape: Qt.PointingHandCursor
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: line.numbered ? 0 : 8
        anchors.rightMargin: 6
        spacing: 12

        Text {
            visible: line.numbered
            Layout.preferredWidth: 28
            horizontalAlignment: Text.AlignRight
            text: line.number
            color: line.lit ? line.selTextColor : Tui.dim
            font.family: Tui.family
            font.pixelSize: Tui.size
        }

        Icon {
            visible: line.icon !== ""
            name: line.icon
            size: 16
            color: line.lit ? line.selTextColor : line.textColor
        }

        Text {
            Layout.fillWidth: true
            text: (line.current ? "● " : "") + line.text
            elide: Text.ElideRight
            color: line.lit ? line.selTextColor : line.textColor
            font.family: Tui.family
            font.pixelSize: Tui.size
            font.bold: line.current || line.lit
        }

        Text {
            visible: line.detail !== ""
            text: line.detail
            color: line.lit ? line.selTextColor : line.detailColor
            font.family: Tui.family
            font.pixelSize: Tui.size
        }

        RowLayout {
            id: acts
            visible: line.selected && children.length > 0
            spacing: 12
        }

        RowLayout {
            id: trail
            visible: children.length > 0
            spacing: 8
        }

        TuiSwitch {
            visible: line.hasSwitch
            stop: false
            checked: line.checked
            onToggled: line.clicked()
        }
    }
}
