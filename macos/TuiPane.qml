// TuiPane.qml - afgerond kader met de titel in de bovenrand. De rand heeft een opening in plaats van
// een achtergrond achter de titel, zodat de blur erdoor zichtbaar blijft.
import QtQuick
import QtQuick.Layouts

Item {
    id: pane

    property string title
    default property alias content: col.data

    readonly property int ruleY: Tui.lineH / 2 + 2

    Layout.fillWidth: true
    implicitHeight: Tui.lineH + col.implicitHeight + 10

    Text {
        id: titleText
        x: 18
        height: Tui.lineH
        verticalAlignment: Text.AlignVCenter
        // "bluetooth · 2 connected": alles na de eerste " · " gedimd
        textFormat: Text.StyledText
        text: {
            const esc = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
            const i = pane.title.indexOf(" · ");
            return i < 0 ? "<b>" + esc(pane.title) + "</b>" : "<b>" + esc(pane.title.slice(0, i)) + "</b><font color=\"" + Tui.dim + "\"> · " + esc(pane.title.slice(i + 3)) + "</font>";
        }
        color: Tui.text
        font.family: Tui.family
        font.pixelSize: Tui.size
        font.capitalization: Font.AllLowercase
    }

    Border {
        y: pane.ruleY
        width: pane.width
        height: pane.height - y
        radius: 10
        borderWidth: 1
        borderColor: Tui.rule
        cutSide: "top"
        cutFrom: titleText.x - 6
        cutTo: titleText.x + titleText.width + 6
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        anchors.topMargin: Tui.lineH + 2
        spacing: 0
    }
}
