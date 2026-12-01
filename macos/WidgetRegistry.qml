// WidgetRegistry.qml
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: reg

    readonly property var map: ({
            "clock": clockComp,
            "date": dateComp,
            "ws": wsComp,
            "window": windowComp,
            "media": mediaComp,
            "bluetooth": bluetoothComp,
            "monitors": monitorsComp,
            "wifi": wifiComp,
            "notifications": notificationsComp,
            "brightness": brightnessComp,
            "volume": volumeComp,
            "cpu": cpuComp,
            "ram": ramComp,
            "gpu": gpuComp,
            "disk": diskComp,
            "battery": batteryComp,
            "power": powerComp,
            "settings": settingsComp,
            "rec": recComp
        })

    function componentFor(name) {
        if (Config.isSpacer(name))
            return spacerComp;
        return map[name] || null;
    }

    Component {
        id: recComp
        RecIndicator {}
    }
    Component {
        id: spacerComp
        Spacer {}
    }
    Component {
        id: clockComp
        Clock {}
    }
    Component {
        id: dateComp
        DateWidget {}
    }
    Component {
        id: wsComp
        Ws {}
    }
    Component {
        id: windowComp
        WindowWidget {}
    }
    Component {
        id: mediaComp
        MediaWidget {}
    }
    Component {
        id: volumeComp
        VolumeWidget {}
    }
    Component {
        id: cpuComp
        CpuWidget {}
    }
    Component {
        id: ramComp
        RamWidget {}
    }
    Component {
        id: gpuComp
        GpuWidget {}
    }
    Component {
        id: diskComp
        DiskWidget {}
    }
    Component {
        id: batteryComp
        BatteryPill {}
    }
    Component {
        id: wifiComp
        WifiDots {}
    }

    Component {
        id: brightnessComp
        Brightness {
            fgColor: Config.fgColor
            accentColor: Config.accentColor
            onClicked: {
                const p = mapToItem(null, width / 2, height / 2);
                BarState.toggle("brightness", p.x, p.y, QsWindow.window.screen);
            }
        }
    }

    Component {
        id: bluetoothComp
        BluetoothIcon {}
    }

    Component {
        id: monitorsComp
        PanelIcon {
            panel: "monitors"
            icon: "monitor"
            dy: 0
        }
    }

    Component {
        id: notificationsComp
        PanelIcon {
            panel: "notifications"
            textLabel: Notifications.dndEnabled ? "dnd" : "not"
            textValue: Notifications.dndEnabled ? "" : Notifications.count
            icon: Notifications.dndEnabled ? "bell-off" : "bell"
            badge: Notifications.dndEnabled || Notifications.count === 0 ? "" : String(Notifications.count)
            dy: 0
            onRightClicked: Notifications.toggleDnd()
        }
    }

    Component {
        id: powerComp
        PowerWidget {}
    }

    Component {
        id: settingsComp
        PanelIcon {
            panel: "settings"
            textLabel: "set"
            // a name from Icons draws a line icon, anything else is a font glyph
            icon: Icons.paths[Config.settingsIcon] ? Config.settingsIcon : (Config.settingsIcon === "" ? "sliders" : "")
            glyph: Config.settingsIcon
            dy: 0
        }
    }
}
