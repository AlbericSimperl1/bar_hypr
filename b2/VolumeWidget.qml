// VolumeWidget.qml
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

Item {
    id: root
    implicitWidth:  flow.implicitWidth
    implicitHeight: flow.implicitHeight

    // same rule as MediaWidget: only shown while a player exists (or the panel is open)
    readonly property bool isOpen: BarState.activePanel === "volume" && QsWindow.window && BarState.screenName === QsWindow.window.screen.name
    visible: Mpris.players.values.length > 0 || isOpen

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real vol: audio ? (audio.volume || 0) : 0
    readonly property int pct: Math.round(vol * 100)

    readonly property string icon: {
        if (muted || pct === 0) return "󰖁";
        if (pct < 33) return "󰕿";
        if (pct < 66) return "󰖀";
        return "󰕾";
    }

    // volume/mute are only readable and writable on bound nodes
    PwObjectTracker {
        objects: [root.sink]
    }

    Flow {
        id: flow
        flow: (Config.barPosition === "left" || Config.barPosition === "right") ? Flow.TopToBottom : Flow.LeftToRight
        spacing: 4

        TextCell {
            visible: Config.textMode
            widgetName: "volume"
            label: "vol"
            value: root.muted ? "mute" : root.pct + "%"
        }
        // fixed 24px cells, centered, so icon and percent share one baseline like the other widgets
        Text {
            visible: !Config.textMode && (Config.volumeIconMode === "icon" || Config.volumeIconMode === "both")
            height: Math.round(24 * Config.widgetScale("volume"))
            verticalAlignment: Text.AlignVCenter
            text: root.icon
            color: Config.fgColor
            font.family: Config.iconFont
            font.pixelSize: Config.iconPx("volume", 24)
        }
        Text {
            visible: !Config.textMode && (Config.volumeIconMode === "percent" || Config.volumeIconMode === "both")
            height: Math.round(24 * Config.widgetScale("volume"))
            verticalAlignment: Text.AlignVCenter
            text: root.pct + "%"
            color: Config.fgColor
            font.family: Config.fontFamily
            font.pixelSize: Config.fontPx("volume", 15)
        }
        // zelfde stijl als de sliders in de panels: balk, 2px lucht, schuifje, 2px lucht, dunne rest.
        // 18px dwars op de bar zodat hij makkelijk te klikken en scrollen blijft
        Item {
            id: volBar
            visible: !Config.textMode && Config.volumeIconMode === "bar"
            readonly property real s: Config.widgetScale("volume")
            readonly property int len: Math.round(35 * s)
            readonly property int thick: Math.round(12 * s)   // ongeveer de glyphhoogte van de iconen ernaast
            readonly property int knob: Math.round((root.muted ? 0 : Math.min(1, root.vol)) * (len - 2))
            readonly property color fill: !root.muted && root.pct > 100 ? "#e6c641" : Qt.rgba(Config.fgColor.r, Config.fgColor.g, Config.fgColor.b, 0.7)
            width: Config.vertical ? Math.max(18, thick) : len + 8
            height: Config.vertical ? len : Math.max(18, thick)

            Repeater {
                // a: positie langs de balk (vanaf links, of vanaf onder op een verticale bar), l: lengte, t: dikte
                model: [
                    {
                        a: 0,
                        l: Math.max(0, volBar.knob - 2),
                        t: Math.max(2, Math.round(4 * volBar.s)),
                        c: volBar.fill
                    },
                    {
                        a: volBar.knob,
                        l: 2,
                        t: volBar.thick,
                        c: Config.fgColor
                    },
                    {
                        a: volBar.knob + 4,
                        l: Math.max(0, volBar.len - volBar.knob - 4),
                        t: Math.max(1, Math.round(2 * volBar.s)),
                        c: "#38ffffff"   // Tui.rest (CSS rgba-string) en Qt.rgba() kwamen hier zwart uit
                    }
                ]
                delegate: Rectangle {
                    required property var modelData
                    x: Config.vertical ? Math.round((volBar.width - modelData.t) / 2) : 4 + modelData.a
                    y: Config.vertical ? volBar.len - modelData.a - modelData.l : Math.round((volBar.height - modelData.t) / 2)
                    width: Config.vertical ? modelData.t : modelData.l
                    height: Config.vertical ? modelData.l : modelData.t
                    color: modelData.c
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.audio)
                    root.audio.muted = !root.audio.muted;
            } else {
                const p = root.mapToItem(null, root.width / 2, root.height / 2);
                BarState.toggle("volume", p.x, p.y, QsWindow.window.screen);
            }
        }
        onWheel: wheel => {
            if (!root.audio) return;
            const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.audio.volume = Math.max(0, Math.min(1.5, root.audio.volume + step));
        }
    }
}
