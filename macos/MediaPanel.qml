// MediaPanel.qml - hoes, titel en bediening met iconen, een zoekbalk en de lijst met spelers (spotify, browser...)
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Qt5Compat.GraphicalEffects

TuiPanel {
    id: root

    readonly property int artSize: 128

    readonly property var players: Mpris.players.values || []
    // gekozen in de lijst; anders wat speelt, anders de eerste die niet gestopt is
    property var chosen: null
    readonly property var activePlayer: {
        if (chosen && players.indexOf(chosen) >= 0)
            return chosen;
        return players.find(p => p && p.isPlaying) || players.find(p => p && p.playbackState !== MprisPlaybackState.Stopped) || players[0] || null;
    }

    function nameOf(p) {
        return String(p.identity || p.desktopEntry || "player").toLowerCase();
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool isPlaying: hasPlayer && activePlayer.isPlaying
    readonly property bool canControl: hasPlayer && activePlayer.canControl
    readonly property string artUrl: hasPlayer && activePlayer.trackArtUrl ? activePlayer.trackArtUrl : ""
    readonly property real trackLength: hasPlayer && activePlayer.lengthSupported ? Math.max(0, activePlayer.length) : 0
    readonly property bool canSeek: hasPlayer && activePlayer.canSeek && trackLength > 0
    property real trackPosition: 0

    function formatTime(s) {
        s = Math.max(0, Math.floor(s));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" : "") + r;
    }

    function syncPosition() {
        if (!activePlayer || !activePlayer.positionSupported) {
            trackPosition = 0;
            return;
        }
        trackPosition = Math.max(0, activePlayer.position);
    }

    Timer {
        interval: 500
        repeat: true
        running: root.hasPlayer && root.visible
        triggeredOnStart: true // direct juiste positie bij openen van het panel
        onTriggered: root.syncPosition()
    }

    Connections {
        target: root.activePlayer
        enabled: root.activePlayer !== null
        function onPositionChanged() {
            root.syncPosition();
        }
        function onTrackTitleChanged() {
            root.syncPosition();
        }
    }

    TuiLine {
        visible: !root.hasPlayer
        numbered: false
        selectable: false
        text: "no player"
        textColor: Tui.dim
    }

    // ── nu speelt ──
    ColumnLayout {
        visible: root.hasPlayer
        Layout.fillWidth: true
        Layout.margins: 8
        Layout.bottomMargin: 2
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            Item {
                Layout.preferredWidth: root.artSize
                Layout.preferredHeight: root.artSize

                Image {
                    id: albumArt
                    anchors.fill: parent
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                }
                Rectangle {
                    id: artMask
                    anchors.fill: parent
                    radius: 10
                    visible: false
                }
                OpacityMask {
                    anchors.fill: parent
                    source: albumArt
                    maskSource: artMask
                    visible: albumArt.status === Image.Ready && root.artUrl !== ""
                }
                Rectangle {
                    anchors.fill: parent
                    visible: albumArt.status !== Image.Ready || root.artUrl === ""
                    radius: 10
                    color: "#1d1d1f"
                    border.width: 1
                    border.color: Tui.rule
                    Icon {
                        anchors.centerIn: parent
                        name: "music"
                        size: 36
                        color: Tui.dim
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root.artSize
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.hasPlayer ? root.nameOf(root.activePlayer) + " · " + (root.isPlaying ? "playing" : "paused") : ""
                    elide: Text.ElideRight
                    color: Tui.dim
                    font.family: Tui.family
                    font.pixelSize: 14
                }
                Text {
                    Layout.fillWidth: true
                    text: root.hasPlayer ? (root.activePlayer.trackTitle || "nothing playing") : ""
                    elide: Text.ElideRight
                    color: Tui.text
                    font.family: Tui.family
                    font.pixelSize: 22
                    font.bold: true
                }
                Text {
                    visible: text !== ""
                    Layout.fillWidth: true
                    text: root.hasPlayer ? (root.activePlayer.trackArtist || "") : ""
                    elide: Text.ElideRight
                    color: Tui.text
                    font.family: Tui.family
                    font.pixelSize: Tui.size
                }
                Text {
                    visible: text !== ""
                    Layout.fillWidth: true
                    text: root.hasPlayer ? (root.activePlayer.trackAlbum || "") : ""
                    elide: Text.ElideRight
                    color: Tui.dim
                    font.family: Tui.family
                    font.pixelSize: Tui.size
                }
                Item {
                    Layout.fillHeight: true
                }

                RowLayout {
                    spacing: 4

                    SIconBtn {
                        icon: "shuffle"
                        toggle: true
                        active: root.hasPlayer && root.activePlayer.shuffle
                        enabled: root.canControl && root.activePlayer.shuffleSupported
                        onActivated: root.activePlayer.shuffle = !root.activePlayer.shuffle
                    }
                    SIconBtn {
                        icon: "prev"
                        enabled: root.canControl
                        onActivated: root.activePlayer.previous()
                    }
                    SIconBtn {
                        icon: root.isPlaying ? "pause" : "play"
                        big: true
                        iconSize: 20
                        enabled: root.canControl
                        onActivated: root.activePlayer.togglePlaying()
                    }
                    SIconBtn {
                        icon: "next"
                        enabled: root.canControl
                        onActivated: root.activePlayer.next()
                    }
                    SIconBtn {
                        icon: "repeat"
                        toggle: true
                        active: root.hasPlayer && root.activePlayer.loopState !== MprisLoopState.None
                        enabled: root.canControl && root.activePlayer.loopSupported
                        onActivated: {
                            const p = root.activePlayer;
                            p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
                        }
                        // herhaal één nummer
                        Text {
                            visible: root.hasPlayer && root.activePlayer.loopState === MprisLoopState.Track
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.rightMargin: 6
                            anchors.topMargin: 3
                            text: "1"
                            color: Tui.text
                            font.family: Tui.family
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.trackLength > 0
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: root.formatTime(root.trackPosition)
                color: Tui.text
                font.family: Tui.family
                font.pixelSize: 14
            }
            TuiMeter {
                from: 0
                to: root.trackLength
                value: root.trackPosition
                interactive: root.canSeek
                onMoved: v => {
                    root.activePlayer.position = v;
                    root.syncPosition();
                }
            }
            Text {
                text: root.formatTime(root.trackLength)
                color: Tui.dim
                font.family: Tui.family
                font.pixelSize: 14
            }
        }
    }

    // ── spelers: spotify, browser, ... ──
    TuiPane {
        visible: root.players.length > 0
        title: "players · " + root.players.length

        Repeater {
            model: root.players
            delegate: TuiLine {
                required property var modelData
                required property int index
                readonly property var p: modelData
                number: String(index + 1)
                text: root.nameOf(p)
                current: p === root.activePlayer
                detail: p.isPlaying ? [p.trackTitle, p.trackArtist].filter(x => x).join(" — ") : "paused" + (p.trackTitle ? " · " + p.trackTitle : "")
                hint: "show"
                onClicked: root.chosen = p
            }
        }
    }
}
