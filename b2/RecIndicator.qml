// RecIndicator.qml - red dot while wf-recorder runs; click stops the recording
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: ic
    property string widgetName: ""   // set by Zone
    property bool recording: false
    readonly property bool wantVisible: recording

    implicitWidth: 18
    implicitHeight: Math.round(24 * Config.widgetScale(widgetName))

    Process {
        id: check
        command: ["pgrep", "-x", "wf-recorder"]
        onExited: code => ic.recording = code === 0
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: check.running = true
    }
    Process {
        id: stopper
        command: [Quickshell.env("HOME") + "/.config/hypr/scripts/record.sh"]
    }

    Text {
        anchors.centerIn: parent
        text: ""
        color: "#ff4444"
        font.family: Config.iconFont
        font.pixelSize: Config.iconPx(ic.widgetName, 16)
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -3
        cursorShape: Qt.PointingHandCursor
        onClicked: stopper.running = true
    }
}
