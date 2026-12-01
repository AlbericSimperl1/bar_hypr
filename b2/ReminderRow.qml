// ReminderRow.qml - één reminder: rondje om af te vinken, titel, en daaronder wanneer en de meldingen
import QtQuick
import QtQuick.Layouts

Item {
    id: row

    property string lead          // tijd vooraan (kalender), leeg in de lijst
    property string title
    property string sub
    property string rel           // rechts: "morgen", "over 4d"
    property color relColor: Tui.dim
    property string hint          // wat een klik op de regel doet; leeg = niets
    signal done
    signal opened

    readonly property bool tuiStop: true
    function activate() {
        if (hint)
            opened();
        else
            done();
    }
    function rowActions() {
        return [check];
    }

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 10

    Rectangle {
        anchors.fill: parent
        radius: 3
        color: Tui.isCursor(row) || (row.hint && rowMa.containsMouse) ? "#14ffffff" : "transparent"
    }

    MouseArea {
        id: rowMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: row.hint ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (row.hint)
            row.opened()
    }

    Rectangle {
        id: check
        readonly property string text: "klaar"
        function activate() {
            row.done();
        }
        x: 4
        y: 6
        width: 18
        height: 18
        radius: 9
        color: checkMa.containsMouse ? "#20ffffff" : "transparent"
        border.width: Tui.sub === check ? 2 : 1.5
        border.color: Tui.sub === check ? Tui.selBg : Tui.dim

        Text {
            anchors.centerIn: parent
            visible: checkMa.containsMouse || Tui.sub === check
            text: "✓"
            color: Tui.text
            font.family: Tui.family
            font.pixelSize: 12
        }
        MouseArea {
            id: checkMa
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.done()
        }
    }

    ColumnLayout {
        id: col
        x: 32
        y: 5
        width: row.width - x - (relText.visible ? relText.width + 16 : 8)
        spacing: 2

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                visible: row.lead !== ""
                Layout.preferredWidth: 56
                text: row.lead
                color: Tui.dim
                font.family: Tui.family
                font.pixelSize: Tui.size
            }
            Text {
                Layout.fillWidth: true
                text: row.title
                elide: Text.ElideRight
                color: Tui.text
                font.family: Tui.family
                font.pixelSize: Tui.size
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: row.lead !== "" ? 66 : 0
            text: row.sub
            elide: Text.ElideRight
            color: Tui.dim
            font.family: Tui.family
            font.pixelSize: 13
        }
    }

    Text {
        id: relText
        visible: row.rel !== ""
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 6
        text: row.rel
        color: row.relColor
        font.family: Tui.family
        font.pixelSize: 14
    }
}
