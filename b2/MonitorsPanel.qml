// MonitorsPanel.qml - displays: layout (drag), extend/duplicate, on/off, rotate. Applies live via `hyprctl eval`.
// shortcut: changes are not written to monitors.lua, so a Hyprland reload/restart resets them.
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

TuiPanel {
    id: root

    mode: "mon"
    total: mons.length

    property var mons: []   // [{name, desc, id, x, y, w, h, pw, ph, refresh, scale, transform, disabled, mirror, focused}]
    readonly property var active: mons.filter(m => !m.disabled)
    readonly property bool duplicate: active.some(m => m.mirror !== "")

    // ── state ──
    onVisibleChanged: if (visible)
        refresh()

    function refresh() {
        if (!query.running)
            query.running = true;
    }

    Process {
        id: query
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let raw = [];
                try {
                    raw = JSON.parse(text);
                } catch (e) {
                    return;
                }
                const byId = {};
                raw.forEach(m => byId[m.id] = m.name);
                root.mons = raw.map(m => {
                    const odd = m.transform % 2 === 1;
                    const pw = m.width || 1920, ph = m.height || 1080;
                    return {
                        name: m.name,
                        desc: m.model || m.description || m.name,
                        x: m.x, y: m.y,
                        w: (odd ? ph : pw) / m.scale,
                        h: (odd ? pw : ph) / m.scale,
                        pw: m.width, ph: m.height,
                        refresh: m.refreshRate,
                        scale: m.scale,
                        transform: m.transform,
                        disabled: m.disabled,
                        mirror: byId[m.mirrorOf] || "",
                        focused: m.focused
                    };
                });
                if (!canvas.dragging)
                    canvas.fit();
            }
        }
    }

    Process {
        id: apply
    }
    Timer {
        id: later
        interval: 500
        onTriggered: root.refresh()
    }

    // m + overrides -> one hl.monitor call. mirror and disabled are always sent: omitted keys keep the old value.
    function lua(m, o) {
        const v = Object.assign({
            x: m.x,
            y: m.y,
            transform: m.transform,
            disabled: m.disabled,
            mirror: m.mirror
        }, o);
        const live = !v.disabled && m.pw > 0;
        const mode = live ? m.pw + "x" + m.ph + "@" + m.refresh.toFixed(2) : "preferred";
        const pos = v.pos || (Math.round(v.x) + "x" + Math.round(v.y));
        return 'hl.monitor({output="' + m.name + '", mode="' + mode + '", position="' + pos + '", scale=' + m.scale + ', transform=' + v.transform + ', disabled=' + v.disabled + ', mirror="' + v.mirror + '"})';
    }

    function run(code) {
        apply.exec(["hyprctl", "eval", code]);
        later.restart();
    }

    // ── actions ──
    function setMirror(on) {
        const src = active.find(m => m.focused) || active[0];
        if (!src || active.length < 2)
            return;
        run(active.filter(m => m !== src).map(m => lua(m, on ? {
                mirror: src.name
            } : {
                mirror: "",
                pos: "auto-right"
            })).join("\n"));
    }
    function toggleOn(m) {
        if (!m.disabled && active.length < 2)
            return; // never switch off the last screen
        run(lua(m, m.disabled ? {
            disabled: false,
            mirror: "",
            pos: "auto-right"
        } : {
            disabled: true
        }));
    }
    function rotate(m) {
        run(lua(m, {
            transform: (m.transform + 1) % 4
        }));
    }
    function move(m, x, y) {
        run(lua(m, {
            x: x,
            y: y
        }));
    }

    // ── ui ──
    TuiPane {
        title: "mode"

        TuiLine {
            text: (root.duplicate ? "[ ]" : "[x]") + " extend"
            hint: "extend"
            current: !root.duplicate
            onClicked: if (root.duplicate)
                root.setMirror(false)
        }
        TuiLine {
            enabled: root.active.length > 1
            text: (root.duplicate ? "[x]" : "[ ]") + " duplicate"
            hint: "duplicate"
            current: root.duplicate
            onClicked: if (!root.duplicate)
                root.setMirror(true)
        }
    }

    TuiPane {
        title: "layout"
        implicitHeight: Tui.lineH + 220 + 9

        Item {
            id: canvas
            Layout.fillWidth: true
            Layout.preferredHeight: 214
            clip: true

            property bool dragging: false
            property real k: 0.1      // screen px per layout px
            property real ox: 0       // layout coord at the canvas' left/top edge
            property real oy: 0

            // fit with room around it so a monitor can be dragged next to any side; frozen while dragging
            function fit() {
                const v = root.mons.filter(m => !root.isHidden(m));
                if (v.length === 0 || width <= 0)
                    return;
                const x0 = Math.min(...v.map(m => m.x)), y0 = Math.min(...v.map(m => m.y));
                const x1 = Math.max(...v.map(m => m.x + m.w)), y1 = Math.max(...v.map(m => m.y + m.h));
                const pad = Math.max(x1 - x0, y1 - y0) * 0.3;
                k = Math.min(width / (x1 - x0 + 2 * pad), height / (y1 - y0 + 2 * pad));
                ox = x0 - (width / k - (x1 - x0)) / 2;
                oy = y0 - (height / k - (y1 - y0)) / 2;
            }
            onWidthChanged: if (!dragging)
                fit()

            Repeater {
                model: root.mons.filter(m => !root.isHidden(m))

                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    readonly property var m: modelData
                    readonly property bool duo: root.duplicate && !m.disabled
                    // position in layout px while dragging, else the real one
                    property real lx: m.x
                    property real ly: m.y

                    x: (lx - canvas.ox) * canvas.k
                    y: (ly - canvas.oy) * canvas.k
                    width: m.w * canvas.k
                    height: m.h * canvas.k
                    radius: 6
                    color: m.disabled ? "#1f1f21" : (drag.pressed ? "#4a4c52" : "#34363b")
                    border.width: 2
                    border.color: m.focused ? Tui.text : Tui.rule
                    opacity: m.disabled ? 0.45 : 1
                    z: drag.pressed ? 2 : 0

                    // screen
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: 3
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)
                    }
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 12
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: root.label(tile.m)
                            color: Tui.text
                            font.family: Tui.family
                            font.pixelSize: 14
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: Math.round(tile.m.w) + "×" + Math.round(tile.m.h)
                            color: Tui.dim
                            font.family: Tui.family
                            font.pixelSize: 12
                        }
                    }

                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        enabled: !tile.m.disabled && !tile.duo
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property real gx: 0
                        property real gy: 0
                        onPressed: mouse => {
                            canvas.dragging = true;
                            const p = mapToItem(canvas, mouse.x, mouse.y);
                            gx = p.x - tile.x;
                            gy = p.y - tile.y;
                        }
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return;
                            const p = mapToItem(canvas, mouse.x, mouse.y);
                            const s = root.snap(tile.m, (p.x - gx) / canvas.k + canvas.ox, (p.y - gy) / canvas.k + canvas.oy, 20 / canvas.k);
                            tile.lx = s.x;
                            tile.ly = s.y;
                        }
                        onReleased: {
                            canvas.dragging = false;
                            if (Math.round(tile.lx) !== Math.round(tile.m.x) || Math.round(tile.ly) !== Math.round(tile.m.y))
                                root.move(tile.m, tile.lx, tile.ly);
                        }
                    }
                }
            }
        }
    }

    TuiPane {
        title: "displays"

        Repeater {
            model: root.mons

            delegate: TuiLine {
                id: row
                required property var modelData
                required property int index
                readonly property var m: modelData
                number: String(index + 1)
                text: m.name + "  " + m.desc
                detail: m.disabled ? "off" : (m.pw + "x" + m.ph + (m.transform ? "  " + m.transform * 90 + "°" : ""))
                detailColor: m.disabled ? Tui.dim : Tui.on
                current: !m.disabled

                TuiAction {
                    text: row.m.disabled ? "enable" : "disable"
                    onClicked: root.toggleOn(row.m)
                }
                TuiAction {
                    visible: !row.m.disabled
                    text: "rotate"
                    onClicked: root.rotate(row.m)
                }
            }
        }
    }

    // mirrors are drawn inside their source in duplicate mode
    function isHidden(m) {
        return m.mirror !== "" && !m.disabled;
    }
    function label(m) {
        return [m.name].concat(mons.filter(o => o.mirror === m.name && !o.disabled).map(o => o.name)).join(" + ");
    }

    // snap a dragged monitor's edges to the others' edges, per axis; (x, y) in layout px
    function snap(m, x, y, thr) {
        const best = (v, size, edges) => {
            let r = v, d = thr;
            edges.forEach(e => [e, e - size].forEach(c => {
                    if (Math.abs(c - v) < d) {
                        d = Math.abs(c - v);
                        r = c;
                    }
                }));
            return r;
        };
        const others = active.filter(o => o !== m && o.name !== m.name && o.mirror === "");
        const xs = [], ys = [];
        others.forEach(o => {
            xs.push(o.x, o.x + o.w);
            ys.push(o.y, o.y + o.h);
        });
        return {
            x: best(x, m.w, xs),
            y: best(y, m.h, ys)
        };
    }
}
