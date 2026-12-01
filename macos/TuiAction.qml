// TuiAction.qml - onderstreepte tekstknop, op de witte selectiebalk of onderaan het panel
import QtQuick
import QtQuick.Layouts

Text {
    id: action
    signal clicked

    property string key           // sneltoets, staat vet voor de tekst
    readonly property bool onGlass: parent !== null && parent.objectName === "tuiButtons"
    Layout.leftMargin: key ? keyText.implicitWidth + 6 : 0

    readonly property bool tuiStop: true
    readonly property string hint: text
    function activate() {
        if (enabled)
            clicked();
    }

    color: onGlass ? Tui.text : Tui.selText
    font.family: Tui.family
    font.pixelSize: Tui.size
    font.underline: onGlass
    font.bold: ma.containsMouse

    Text {
        id: keyText
        visible: action.key !== ""
        anchors.right: parent.left
        anchors.rightMargin: 6
        text: action.key
        color: action.color
        font.family: action.font.family
        font.pixelSize: action.font.pixelSize
        font.bold: true
    }

    // ligt over de tekst: de kleur van de actie zelf hangt af van waar hij staat
    Rectangle {
        visible: Tui.isCursor(action) || Tui.sub === action
        anchors.fill: parent
        anchors.margins: -3
        radius: 4
        color: action.onGlass ? Tui.selBg : Tui.modeBg
        Text {
            anchors.centerIn: parent
            text: action.text
            color: action.onGlass ? Tui.selText : Tui.selBg
            font: action.font
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: action.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: action.clicked()
    }
}
