// Ws.qml - workspace indicator, Config.workspaceStyle:
//   pills     - bars, active longest
//   numbers   - numbers on translucent squares
//   box       - active number inverted in a full-thickness square
//   underline - numbers, active one underlined
//   brackets  - plain numbers, active one as [n]
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root
    implicitWidth: flow.implicitWidth
    // horizontaal altijd de hele barhoogte, zodat de pills op het midden van de bar staan en niet op dat van de zone
    implicitHeight: !vertical ? Config.barHeight : flow.implicitHeight

    readonly property bool vertical: Config.barPosition === "left" || Config.barPosition === "right"
    readonly property string style: Config.workspaceStyle
    readonly property bool numbered: style !== "pills"
    // box / underline / brackets: one px below the clock & date text
    readonly property int textPx: Math.min(Config.fontPx("clock", 19), Config.fontPx("date", 17))

    // every bar shows the workspaces of its own monitor
    readonly property var monitor: QsWindow.window && QsWindow.window.screen ? Hyprland.monitorFor(QsWindow.window.screen) : null
    // each monitor owns its own id block, labelled 1..count: 1st monitor 1-9, 2nd 11-19, ...
    // shortcut: monitor order = Hyprland monitor id order, so blocks can swap after replugging; pin per output name if that bites
    readonly property int base: {
        if (!monitor)
            return 0;
        const ids = Hyprland.monitors.values.map(m => m.id).sort((a, b) => a - b);
        return Math.max(0, ids.indexOf(monitor.id)) * Math.ceil(Config.workspaceCount / 10) * 10;
    }

    function fg(a) {
        return Qt.rgba(Config.fgColor.r, Config.fgColor.g, Config.fgColor.b, a);
    }

    Process {
        id: dispatch
    }

    function run(expr) {
        dispatch.command = ["hyprctl", "dispatch", expr];
        dispatch.running = true;
    }

    Flow {
        id: flow
        // op hele pixels, anders worden de pills wazig
        y: root.vertical ? 0 : Math.round((root.height - height) / 2)
        flow: root.vertical ? Flow.TopToBottom : Flow.LeftToRight
        spacing: root.style === "box" || root.style === "brackets" ? 2 : 5.5

        Repeater {
            model: Config.workspaceCount

            delegate: Rectangle {
                id: pill
                required property int index
                readonly property int wsId: root.base + index + 1

                readonly property bool isActive: root.monitor ? (root.monitor.activeWorkspace !== null && root.monitor.activeWorkspace.id === wsId) : (Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === wsId)
                readonly property bool hasWindows: {
                    if (!Hyprland.toplevels)
                        return false;
                    return Hyprland.toplevels.values.some(t => t.workspace && t.workspace.id === wsId);
                }
                property bool hovered: false

                readonly property real len: {
                    switch (root.style) {
                    case "pills":
                        return (isActive ? 80 : (hasWindows ? 40 : 20)) * Config.widgetScale("ws");
                    case "box":
                        return Config.barHeight;
                    case "underline":
                        return Math.round(root.textPx * 1.4);
                    case "brackets": // fixed width so the brackets don't shift neighbours
                        return Math.round(root.textPx * 1.9);
                    default:
                        return Config.barHeight - 2;
                    }
                }
                readonly property real thick: root.style === "pills" ? Math.round(7 * Config.widgetScale("ws")) : (root.style === "box" ? Config.barHeight : Config.barHeight - 2)

                width: root.vertical ? thick : len
                height: root.vertical ? len : thick
                radius: root.style === "box" ? 0 : (root.style === "numbers" ? 6 : 3)
                color: {
                    switch (root.style) {
                    case "pills":
                        return isActive ? "#fff7e5" : (hovered ? "#99fff7e5" : "#55fff7e5");
                    case "numbers":
                        return Qt.rgba(1, 1, 1, isActive ? 0.35 : (hasWindows ? 0.15 : (hovered ? 0.08 : 0)));
                    case "box":
                        return isActive ? Config.fgColor : (hovered ? root.fg(0.1) : "transparent");
                    default:
                        return hovered ? root.fg(0.08) : "transparent";
                    }
                }

                Behavior on width {
                    NumberAnimation {
                        duration: 100
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 100
                    }
                }

                Text {
                    visible: root.numbered
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: {
                        const n = pill.index === 9 ? "0" : (pill.index + 1).toString();
                        return root.style === "brackets" && pill.isActive ? "[" + n + "]" : n;
                    }
                    color: {
                        if (root.style === "numbers")
                            return Qt.rgba(1, 1, 1, pill.isActive ? 1 : (pill.hasWindows ? 0.7 : 0.4));
                        if (root.style === "box" && pill.isActive)
                            return Qt.rgba(Config.barBg.r, Config.barBg.g, Config.barBg.b, 1);
                        return root.fg(pill.isActive || pill.hasWindows ? 1 : 0.45);
                    }
                    font.bold: pill.isActive || root.style !== "numbers"
                    font.family: Config.fontFamily
                    font.pixelSize: root.style === "numbers" ? Math.round(14 * Config.widgetScale("ws")) : root.textPx
                }

                // underline style: rounded bar under the active number
                Rectangle {
                    visible: root.style === "underline" && pill.isActive
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    height: Math.max(2, Math.round(2 * Config.widgetScale("ws")))
                    radius: height / 2
                    color: Config.fgColor
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -2
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onEntered: pill.hovered = true
                    onExited: pill.hovered = false
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton)
                            root.run("hl.dsp.focus({workspace = " + pill.wsId + "})");
                        else
                            root.run("hl.dsp.window.move({workspace = " + pill.wsId + "})");
                    }
                }
            }
        }
    }
}
