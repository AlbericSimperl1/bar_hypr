// Zone.qml
import QtQuick
import QtQuick.Layouts
import Quickshell

GridLayout {
    id: zoneRoot
    property string zone: "left"
    readonly property bool vertical: Config.barPosition === "left" || Config.barPosition === "right"
    readonly property int n: Math.max(1, rep.count)

    flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rows: vertical ? n : 1
    columns: vertical ? 1 : n
    rowSpacing: Config.widgetSpacing
    columnSpacing: Config.widgetSpacing

    Repeater {
        id: rep
        model: Config.widgetsForZone(zoneRoot.zone)

        delegate: Loader {
            id: slot
            required property string modelData
            sourceComponent: WidgetRegistry.componentFor(modelData)
            onLoaded: {
                if (item && item.widgetName !== undefined)
                    item.widgetName = modelData;
            }
            Layout.alignment: zoneRoot.vertical ? Qt.AlignHCenter : Qt.AlignVCenter
            visible: !item || item.wantVisible === undefined || item.wantVisible

            // streepje onder de widget waarvan het panel open staat: de klik die het opende viel in deze widget
            readonly property bool panelOwner: {
                if (!BarState.panelOpen || !BarState.fromBar || !QsWindow.window || BarState.screenName !== QsWindow.window.screen.name)
                    return false;
                const p = slot.mapToItem(null, 0, 0);
                return BarState.clickX >= p.x && BarState.clickX <= p.x + width && BarState.clickY >= p.y && BarState.clickY <= p.y + height;
            }
            // hover: zelfde aanwijzer, lager alpha; niet op spacers en widgets zonder klik/panel
            readonly property bool hoverable: !Config.isSpacer(modelData) && ["ws", "clock", "battery"].indexOf(modelData) < 0
            HoverHandler {
                id: hov
                enabled: slot.hoverable
            }
            readonly property bool lit: panelOwner || hov.hovered
            readonly property bool pill: Config.widgetIndicator === "pill"

            // eilandje achter de widget (stijl "pill"): zwak bij hover, sterker als zijn panel open is
            Rectangle {
                visible: slot.pill && slot.lit
                z: -1
                // de hele dikte van de bar, zoals de "box"-stijl van de workspaces
                width: Config.vertical ? Config.barHeight : slot.width + 12
                height: Config.vertical ? slot.height + 12 : Config.barHeight
                anchors.centerIn: parent
                color: Qt.rgba(Config.fgColor.r, Config.fgColor.g, Config.fgColor.b, slot.panelOwner ? 0.25 : 0.12)
            }

            // lijntje tegen de binnenrand van de bar (de kant van de panels), over de breedte van de widget
            Rectangle {
                readonly property var win: QsWindow.window
                readonly property string pos: Config.barPosition
                // binnenrand in venstercoördinaten -> in die van de widget; opnieuw berekend bij elk openen
                readonly property point edge: {
                    if (!slot.lit || !win)
                        return Qt.point(0, 0);
                    const e = pos === "top" || pos === "left" ? win.bt : (pos === "bottom" ? win.height : win.width) - win.bt;
                    return slot.mapFromItem(null, e, e);
                }
                visible: !slot.pill && slot.lit
                opacity: slot.panelOwner ? 1 : 0.35
                x: Config.vertical ? (pos === "left" ? edge.x - 2 : edge.x) : 0
                y: Config.vertical ? 0 : (pos === "top" ? edge.y - 2 : edge.y)
                width: Config.vertical ? 2 : slot.width
                height: Config.vertical ? slot.height : 2
                color: Config.fgColor
            }
        }
    }
}
