// BarState.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    property bool panelOpen: false
    property string activePanel: "none"
    property real clickX: 0
    property real clickY: 0
    // name of the screen the panel opened on; only that screen's bar shows it
    property string screenName: ""
    // geopend met een klik op een widget (niet via IPC / een melding): de bar onderstreept dan die widget
    property bool fromBar: false

    // van workspace wisselen sluit het open panel
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "workspace")
                root.close();
        }
    }

    function toggle(panel, x, y, screen) {
        if (panelOpen && activePanel === panel && screenName === (screen ? screen.name : "")) {
            panelOpen = false;
            activePanel = "none";
        } else {
            clickX = x !== undefined ? x : 0;
            clickY = y !== undefined ? y : 0;
            screenName = screen ? screen.name : "";
            activePanel = panel;
            panelOpen = true;
            fromBar = true;
        }
    }

    // qs -p ~/bar_hypr/macos ipc call bar toggle settings
    IpcHandler {
        target: "bar"
        function toggle(panel: string): void {
            const s = root.focusedScreen();
            root.toggle(panel, s.width / 2, s.height / 2, s);
            root.fromBar = false;
        }
    }

    function focusedScreen() {
        const m = Hyprland.focusedMonitor;
        return Quickshell.screens.find(x => m && x.name === m.name) || Quickshell.screens[0];
    }

    // opent (sluit nooit) een panel op de gefocuste monitor, bv. vanuit een melding
    function show(panel) {
        const s = focusedScreen();
        if (!(panelOpen && activePanel === panel && screenName === s.name))
            toggle(panel, s.width / 2, s.height / 2, s);
        fromBar = false;
    }

    function close() {
        panelOpen = false;
        activePanel = "none";
    }
}
