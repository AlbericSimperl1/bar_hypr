// Tui.qml - de TUI-stijl van rust-launcher (ui/theme.rs) voor alle panels
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: tui

    // macOS-donker: glas, witte selectie, systeemgroen/-rood
    readonly property color text: "#f5f5f7"
    readonly property color dim: "#a1a1a6"
    readonly property color rule: "#29ffffff"
    readonly property color selBg: "#f5f5f7"
    readonly property color selText: "#1d1d1f"
    readonly property color on: "#30d158"
    readonly property color danger: "#ff453a"
    readonly property color accent: Config.accentColor
    readonly property color modeBg: "#1d1d1f"
    readonly property string rest: "rgba(255, 255, 255, 0.22)"

    readonly property string family: Config.fontFamily
    readonly property int size: 17
    readonly property int statusSize: 16
    readonly property int lineH: 28
    readonly property int meterH: 12

    // selectie: de regel onder de muis, of waar de pijltjes staan zolang de muis niet bewoog
    property Item cursor: null
    property Item sub: null       // actie op de regel, gekozen met links/rechts
    property bool keys: false

    readonly property Item current: cursor && cursor.visible ? cursor : null

    function reset() {
        cursor = null;
        sub = null;
        keys = false;
    }

    function isCursor(item) {
        return keys && cursor === item;
    }

    // stops zijn items met tuiStop, in beeldvolgorde
    function stopsIn(item, out) {
        const kids = item.children;
        for (let i = 0; i < kids.length; i++) {
            const c = kids[i];
            if (!c.visible)
                continue;
            if (c.tuiStop && c.enabled)
                out.push(c);
            else if (!c.tuiStop)
                stopsIn(c, out);
        }
        return out;
    }

    function step(root, d) {
        const all = stopsIn(root, []);
        keys = true;
        sub = null;
        if (all.length === 0)
            return;
        const i = all.indexOf(current);
        cursor = i < 0 ? all[d > 0 ? 0 : all.length - 1] : all[(i + d + all.length) % all.length];
    }

    // links/rechts: waarde aanpassen, door de acties van de regel, of naar de buur (tabs, knoppen)
    function sideways(root, d) {
        const c = current;
        keys = true;
        if (c && c.adjust) {
            c.adjust(d);
        } else if (c && c.rowActions) {
            const acts = c.rowActions();
            const i = acts.indexOf(sub) + d;
            sub = i === -2 ? acts[acts.length - 1] || null : acts[i] || null;
        } else {
            step(root, d);
        }
    }

    function enter() {
        if (sub && sub.visible)
            sub.activate();
        else if (current)
            current.activate();
    }

    // zichtbare, bruikbare TuiActions in de gegeven rijen
    function actionsIn(rows) {
        const out = [];
        rows.forEach(r => stopsIn(r, out));
        return out;
    }
}
