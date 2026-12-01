// TuiBars.qml - signaalsterkte als vier oplopende staafjes
import QtQuick

Row {
    id: bars
    property int pct: 0
    property bool selected: false
    property color color: selected ? Tui.selText : Tui.text
    readonly property int lit: Math.max(1, Math.min(4, Math.ceil(pct / 25)))

    height: 13
    spacing: 2

    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            y: bars.height - height
            width: 3
            height: 4 + index * 3
            radius: 1
            color: bars.color
            opacity: index < bars.lit ? 1 : 0.25
        }
    }
}
