// shell.qml
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root

    // singletons laden pas bij eerste gebruik: Osd moet altijd draaien (watchers + IPC)
    readonly property var osd: Osd
    readonly property var reminders: Reminders

    // a click anywhere outside the bars/panels (any screen) closes the open panel
    HyprlandFocusGrab {
        active: BarState.panelOpen
        windows: bars.instances.map(s => s.bar)
        onCleared: BarState.close()
    }

    Variants {
        id: bars
        model: Quickshell.screens

        delegate: Scope {
            id: perScreen
            required property var modelData
            readonly property var bar: win

            NotificationToast {
                screen: perScreen.modelData
            }

            PanelWindow {
                id: win
                screen: perScreen.modelData
                color: "transparent"

                // Top (not Overlay): Hyprland hides Top-layer surfaces behind fullscreen windows
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

                // ── geometry helpers (ALWAYS referenced as win.* from child objects) ──
                readonly property string pos: Config.barPosition
                readonly property bool horizontal: pos === "top" || pos === "bottom"
                // bar thickness = content height + border on the thick-axis sides, so the border grows outward instead of eating the content
                readonly property real bt: Config.barHeight + (horizontal ? bwOn("top") + bwOn("bottom") : bwOn("left") + bwOn("right"))
                function bwOn(s) {
                    return barBorderSides.indexOf(s) >= 0 ? Config.borderWidth : 0;
                }

                // side margin is applied to the bar surface (not the window) so panels keep full room
                readonly property real sideM: Math.max(0, Math.min(Config.barSideMargin, (horizontal ? width : height) / 2 - 60))

                readonly property real barX: horizontal ? sideM : (pos === "left" ? 0 : width - bt)
                readonly property real barY: horizontal ? (pos === "top" ? 0 : height - bt) : sideM
                readonly property real barW: horizontal ? Math.max(0, width - 2 * sideM) : bt
                readonly property real barH: horizontal ? bt : Math.max(0, height - 2 * sideM)

                // the shared panel state only renders on the screen it was opened from
                readonly property bool panelHere: BarState.panelOpen && BarState.screenName === perScreen.modelData.name

                readonly property real panelW: Config.panelWidthFor(BarState.activePanel)
                readonly property real contentH: {
                    switch (BarState.activePanel) {
                    case "media":
                        return mediaPanel.neededHeight;
                    case "bluetooth":
                        return bluetoothPanel.neededHeight;
                    case "wifi":
                        return wifiPanel.neededHeight;
                    case "notifications":
                        return notificationPanel.neededHeight;
                    case "power":
                        return powerPanel.neededHeight;
                    case "brightness":
                        return brightnessPanel.neededHeight;
                    case "monitors":
                        return monitorsPanel.neededHeight;
                    case "volume":
                        return volumePanel.neededHeight;
                    case "sysmon":
                        return sysmonPanel.neededHeight;
                    case "calendar":
                    case "reminders":
                        return calendarPanel.neededHeight;
                    case "settings":
                        return Config.panelHeightFor("settings", 620);
                    }
                    return 0;
                }
                readonly property real panelH: BarState.activePanel === "settings" ? Config.panelHeightFor("settings", 620) : (Config.panelsAutoSize ? Math.min(Config.panelMaxHeight, Math.max(Config.panelMinHeight, contentH + 16)) : Config.panelHeightFor(BarState.activePanel, Config.panelMaxHeight))

                readonly property real panelX: {
                    if (horizontal) {
                        const inset = Config.panelRadius + 2;
                        const maxLeft = width - inset - panelW;
                        return Math.max(inset, Math.min(BarState.clickX - panelW / 2, maxLeft));
                    }
                    return pos === "left" ? bt + Config.barGap : width - bt - Config.barGap - panelW;
                }
                readonly property real panelY: {
                    if (horizontal)
                        return pos === "top" ? bt + Config.barGap : height - bt - Config.barGap - panelH;
                    const inset = Config.panelRadius + 2;
                    const maxTop = height - inset - panelH;
                    return Math.max(inset, Math.min(BarState.clickY - panelH / 2, maxTop));
                }

                // border sides: "pos" is the screen-edge side, "inner" faces the panels, "ends" are the two bar ends
                readonly property string inner: ({ top: "bottom", bottom: "top", left: "right", right: "left" })[pos]
                readonly property var ends: horizontal ? ["left", "right"] : ["top", "bottom"]
                readonly property var barBorderSides: Config.borderUnderline ? [inner] : [inner].concat(Config.barMargin > 0 ? [pos] : [], sideM > 0 ? ends : [])
                readonly property var panelBorderSides: ends.concat([inner], !Config.borderUnderline && Config.barGap > 0 ? [pos] : [])
                // a panel touching the bar opens the bar's inner line so both outlines read as one
                readonly property bool panelJoined: panelHere && Config.barGap === 0

                anchors.top: horizontal ? (pos === "top") : true
                anchors.bottom: horizontal ? (pos === "bottom") : true
                anchors.left: horizontal ? true : (pos === "left")
                anchors.right: horizontal ? true : (pos === "right")

                margins.top: pos === "top" ? Config.barMargin : 0
                margins.bottom: pos === "bottom" ? Config.barMargin : 0
                margins.left: pos === "left" ? Config.barMargin : 0
                margins.right: pos === "right" ? Config.barMargin : 0

                exclusiveZone: bt + 2

                implicitHeight: horizontal ? (bt + Config.barGap + Config.panelMaxHeight) : 0
                implicitWidth: horizontal ? 0 : (bt + Config.barGap + Config.panelWidthMax)

                mask: Region {
                    Region {
                        x: win.barX
                        y: win.barY
                        width: win.barW
                        height: win.barH
                    }
                    Region {
                        x: win.panelX
                        y: win.panelY
                        width: win.panelHere ? win.panelW : 0
                        height: win.panelHere ? win.panelH : 0
                    }
                }

                BackgroundEffect.blurRegion: Region {
                    Region {
                        x: win.barX
                        y: win.barY
                        width: win.barW
                        height: win.barH
                        radius: Config.barRadius
                    }
                    Region {
                        x: win.panelX
                        y: win.panelY
                        width: win.panelHere ? win.panelW : 0
                        height: win.panelHere ? win.panelH : 0
                        radius: Config.panelRadius
                    }
                }

                property bool hovered: false

                Timer {
                    id: closeTimer
                    interval: 200
                    onTriggered: {
                        if (!win.hovered)
                            BarState.close();
                    }
                }

                onHoveredChanged: {
                    if (hovered)
                        closeTimer.stop();
                    else if (win.panelHere)
                        closeTimer.start();
                }

                Item {
                    id: windowRoot
                    anchors.fill: parent

                    HoverHandler {
                        onHoveredChanged: win.hovered = hovered
                    }

                    Rectangle {
                        id: barSurface
                        x: win.barX
                        y: win.barY
                        width: win.barW
                        height: win.barH
                        color: Config.barBg
                        radius: Config.barRadius

                        Border {
                            anchors.fill: parent
                            radius: Config.barRadius
                            sides: win.barBorderSides
                            cutSide: win.panelJoined ? win.inner : ""
                            cutFrom: (win.horizontal ? win.panelX - win.barX : win.panelY - win.barY) + Config.panelBorderWidth
                            cutTo: (win.horizontal ? win.panelX + win.panelW - win.barX : win.panelY + win.panelH - win.barY) - Config.panelBorderWidth
                        }

                        // empty bar space closes the panel; widgets sit on top and take their own clicks
                        MouseArea {
                            anchors.fill: parent
                            enabled: BarState.panelOpen
                            onClicked: BarState.close()
                        }

                        Item {
                            anchors.fill: parent
                            anchors.leftMargin: (win.horizontal ? Config.barInset : 0) + win.bwOn("left")
                            anchors.rightMargin: (win.horizontal ? Config.barInset : 0) + win.bwOn("right")
                            anchors.topMargin: (win.horizontal ? 0 : Config.barInset) + win.bwOn("top")
                            anchors.bottomMargin: (win.horizontal ? 0 : Config.barInset) + win.bwOn("bottom")
                            // dim the whole bar content while another monitor has focus
                            readonly property var monitor: Hyprland.monitorFor(perScreen.modelData)
                            opacity: monitor && !monitor.focused ? 1 - Config.barDimPct / 100 : 1

                            BarContent {
                                anchors.fill: parent
                            }
                        }
                    }

                    Rectangle {
                        id: panelSurface
                        x: win.panelX
                        y: win.panelY
                        width: win.panelW
                        height: win.panelH
                        visible: win.panelHere
                        color: Config.panelBg
                        radius: Config.panelRadius
                        clip: true

                        Border {
                            anchors.fill: parent
                            radius: Config.panelRadius
                            sides: win.panelBorderSides
                            borderWidth: Config.panelBorderWidth
                        }

                        Item {
                            anchors.fill: parent
                            anchors.margins: 8

                            MediaPanel {
                                id: mediaPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "media"
                            }

                            BluetoothPanel2 {
                                id: bluetoothPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "bluetooth"
                            }

                            WifiPanel {
                                id: wifiPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "wifi"
                            }

                            NotificationPanel {
                                id: notificationPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "notifications"
                            }

                            PowerPanel {
                                id: powerPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "power"
                            }

                            BrightnessPanel {
                                id: brightnessPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "brightness"
                            }

                            MonitorsPanel {
                                id: monitorsPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "monitors"
                            }

                            VolumePanel {
                                id: volumePanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "volume"
                            }

                            SysmonPanel {
                                id: sysmonPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "sysmon"
                            }

                            CalendarPanel {
                                id: calendarPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "calendar" || BarState.activePanel === "reminders"
                            }

                            SettingsPanel {
                                id: settingsPanel
                                anchors.fill: parent
                                visible: BarState.activePanel === "settings"
                            }
                        }
                    }
                }
            }
        }
    }
}
