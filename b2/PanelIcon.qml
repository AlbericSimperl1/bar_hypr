// PanelIcon.qml - fixed-height cell, glyph centered, click toggles a panel
import QtQuick
import Quickshell

Item {
    id: ic
    property string widgetName: ""   // set by Zone
    property string panel: ""
    property string glyph: ""
    property int size: 25
    property real dy: 0            // per-icon vertical nudge
    property string textLabel: ""  // Config.textMode: shown instead of the glyph
    property string textValue: ""
    readonly property bool asText: Config.textMode && textLabel !== ""
    default property alias extra: overlay.data
    signal rightClicked

    implicitWidth: asText ? cell.width : Math.max(18, label.implicitWidth)
    implicitHeight: Math.round(24 * Config.widgetScale(widgetName))

    TextCell {
        id: cell
        visible: ic.asText
        anchors.centerIn: parent
        widgetName: ic.widgetName
        label: ic.textLabel
        value: ic.textValue
    }

    Text {
        id: label
        visible: !ic.asText
        anchors.centerIn: parent
        anchors.verticalCenterOffset: ic.dy
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        text: ic.glyph
        color: Config.fgColor
        font.family: Config.iconFont
        font.pixelSize: Config.iconPx(ic.widgetName, ic.size)
    }

    Item {
        id: overlay
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -3
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                ic.rightClicked();
            } else {
                const p = ic.mapToItem(null, ic.width / 2, ic.height / 2);
                BarState.toggle(ic.panel, p.x, p.y, QsWindow.window.screen);
            }
        }
    }
}
