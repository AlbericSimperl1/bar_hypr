// TuiSwitch.qml - schakelaar zoals macOS: pil met een rond-vierkant knopje, groen als hij aan staat
import QtQuick

Rectangle {
    id: sw
    property bool checked: false
    signal toggled(bool v)

    property bool stop: true      // false: hoort bij een TuiLine, die de toets afhandelt
    readonly property bool tuiStop: stop
    readonly property string hint: "toggle"
    function activate() {
        toggled(!checked);
    }

    implicitWidth: 34
    implicitHeight: 20
    radius: 7
    color: checked ? Tui.on : (ma.containsMouse ? "#3dffffff" : "#2effffff")
    border.width: Tui.isCursor(sw) ? 2 : 0
    border.color: Tui.selBg

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        x: sw.checked ? sw.width - width - 2 : 2
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 5
        color: Tui.selBg
        Behavior on x {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled(!sw.checked)
    }
}
