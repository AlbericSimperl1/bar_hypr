// TuiMeter.qml - slider (balk, schuifje, rest), ook als alleen-lezen meter: slepen, klikken en optioneel scrollen
import QtQuick
import QtQuick.Layouts

Item {
    id: meter

    property real from: 0
    property real to: 100
    property real value: 0
    property real tick: -1        // streepje op deze waarde, bv. 100% bij volume tot 150%
    property string label
    property bool muted: false
    property color color: Tui.text
    property bool interactive: true
    property real wheelStep: 0    // 0: scrollen gaat door naar de lijst eromheen

    signal moved(real v)
    signal touched

    readonly property bool tuiStop: interactive
    readonly property string hint: ""
    function adjust(d) {
        const step = wheelStep > 0 ? wheelStep : (to - from) / 20;
        moved(Math.max(from, Math.min(to, value + d * step)));
    }
    function activate() {
    }

    readonly property real fraction: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0

    Layout.fillWidth: true
    implicitHeight: Tui.lineH

    Text {
        id: labelText
        visible: meter.label !== ""
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: meter.label
        color: Tui.dim
        font.family: Tui.family
        font.pixelSize: Tui.size
    }

    Canvas {
        id: bar
        anchors.left: parent.left
        anchors.right: labelText.visible ? labelText.left : parent.right
        anchors.rightMargin: labelText.visible ? 12 : 0
        anchors.verticalCenter: parent.verticalCenter
        height: Tui.meterH

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const fill = meter.muted ? Tui.dim : meter.color;
            const mid = Math.round(height / 2);
            if (!meter.interactive) {
                // alleen-lezen (batterij, schijf): volle balk en dunne rest, zonder schuifje
                const w = Math.round(meter.fraction * width);
                ctx.fillStyle = fill;
                ctx.fillRect(0, mid - 2, w, 4);
                ctx.fillStyle = Tui.rest;
                ctx.fillRect(w, mid - 1, width - w, 2);
                return;
            }
            // balk tot het schuifje, 2px lucht aan elke kant, dan een dunne rest
            const gap = 2, knob = 2;
            const x = Math.round(meter.fraction * (width - knob));
            ctx.fillStyle = fill;
            if (x - gap > 0)
                ctx.fillRect(0, mid - 2, x - gap, 4);
            ctx.fillStyle = Tui.rest;
            if (width - x - knob - gap > 0)
                ctx.fillRect(x + knob + gap, mid - 1, width - x - knob - gap, 2);
            ctx.fillStyle = Tui.selBg;
            ctx.fillRect(x, 0, knob, height);
            if (meter.tick >= meter.from) {
                ctx.fillStyle = Tui.dim;
                ctx.fillRect(Math.round((meter.tick - meter.from) / (meter.to - meter.from) * (width - 1)), mid - 4, 1, 8);
            }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onAvailableChanged: requestPaint()
        Connections {
            target: meter
            function onFractionChanged() {
                bar.requestPaint();
            }
            function onMutedChanged() {
                bar.requestPaint();
            }
            function onColorChanged() {
                bar.requestPaint();
            }
            function onInteractiveChanged() {
                bar.requestPaint();
            }
        }
    }

    Rectangle {
        visible: Tui.isCursor(meter)
        anchors.fill: bar
        anchors.margins: -3
        radius: 4
        color: "transparent"
        border.color: Tui.selBg
    }

    MouseArea {
        anchors.left: bar.left
        anchors.right: bar.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        enabled: meter.interactive
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        function apply(x) {
            meter.moved(meter.from + (meter.to - meter.from) * Math.max(0, Math.min(1, x / width)));
        }
        onPressed: m => {
            meter.touched();
            apply(m.x);
        }
        onPositionChanged: m => {
            if (pressed)
                apply(m.x);
        }
        onWheel: w => {
            if (meter.wheelStep > 0)
                meter.moved(Math.max(meter.from, Math.min(meter.to, meter.value + (w.angleDelta.y > 0 ? meter.wheelStep : -meter.wheelStep))));
            else
                w.accepted = false;
        }
    }
}
