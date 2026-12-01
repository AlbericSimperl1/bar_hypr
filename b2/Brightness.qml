// quickshell/modules/components/BrightnessWidget.qml
import QtQuick 2.15
import QtQuick.Layouts 1.15
import Quickshell

Item {
    id: brightnessWidgetRoot

    implicitWidth: Config.textMode ? cell.width : Math.round(24 * Config.widgetScale("brightness"))
    implicitHeight: Math.round(24 * Config.widgetScale("brightness"))
    Layout.preferredWidth: 18
    Layout.preferredHeight: 24
    Layout.alignment: Qt.AlignVCenter

    property string fontFamily: Config.fontFamily
    property color fgColor: Config.fgColor
    property color accentColor: Config.accentColor
    property int iconSize: 29
    property int offsetY: -1

    readonly property int currentBrightness: Math.max(0, Osd.brightness)
    property bool nightlightActive: false

    signal clicked
    signal rightClicked

    readonly property string icon: {
        let step = Math.min(3, Math.floor(currentBrightness / 25.01));
        if (nightlightActive) {
            let moonIcons = ["󰽤", "󰽥", "󰽦", "󰽢"];
            return moonIcons[step];
        } else {
            let sunIcons = ["󰃞", "󰃟", "󰃝", "󰃠"];
            return sunIcons[step];
        }
    }

    TextCell {
        id: cell
        visible: Config.textMode
        anchors.centerIn: parent
        widgetName: "brightness"
        label: "brt"
        value: brightnessWidgetRoot.currentBrightness + "%"
    }

    Text {
        visible: !Config.textMode
        anchors.centerIn: parent
        text: brightnessWidgetRoot.icon
        color: brightnessWidgetRoot.nightlightActive ? brightnessWidgetRoot.accentColor : brightnessWidgetRoot.fgColor
        font.family: brightnessWidgetRoot.fontFamily
        font.pixelSize: brightnessWidgetRoot.iconSize

        anchors.verticalCenterOffset: brightnessWidgetRoot.offsetY

        Behavior on color {
            ColorAnimation {
                duration: 15
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                brightnessWidgetRoot.clicked();
            } else if (mouse.button === Qt.RightButton) {
                brightnessWidgetRoot.nightlightActive = !brightnessWidgetRoot.nightlightActive;
                Quickshell.execDetached(["sh", "-c", "~/.config/hypr/scripts/nightlight.sh " + (brightnessWidgetRoot.nightlightActive ? "force" : "off")]);
                brightnessWidgetRoot.rightClicked();
            }
        }

        onWheel: wheel => {
            if (wheel.angleDelta.y !== 0)
                Osd.setBrightness(Osd.brightness + (wheel.angleDelta.y > 0 ? 5 : -5));
        }
    }
}
