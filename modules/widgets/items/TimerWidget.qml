import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// Countdown timer in the postcard style: the digits sit over the sky, the
// plate underneath holds the remaining-time bar and the buttons.
Item {
    id: root

    readonly property color panelFill: Theme.widgetPlate
    readonly property int plateHeight: 86

    property int presetMinutes: 25
    property real remainingMs: root.presetMinutes * 60000
    property bool running: false
    property real deadline: 0

    readonly property real totalMs: root.presetMinutes * 60000
    readonly property bool done: root.remainingMs <= 0

    // The countdown ends in a toast, not just red digits: a timer nobody
    // notices is a timer that does not work.
    onDoneChanged: {
        if (!root.done)
            return;
        Notifs.post("таймер", "clock", "время вышло",
            root.presetMinutes + " мин позади", false);
    }

    function display(ms: real): string {
        const total = Math.max(0, Math.ceil(ms / 1000));
        const m = Math.floor(total / 60);
        const s = total % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    function toggle(): void {
        if (root.running) {
            root.remainingMs = Math.max(0, root.deadline - Date.now());
            root.running = false;
            return;
        }
        if (root.remainingMs <= 0)
            root.remainingMs = root.totalMs;
        root.deadline = Date.now() + root.remainingMs;
        root.running = true;
    }

    function reset(): void {
        root.running = false;
        root.remainingMs = root.totalMs;
    }

    function cyclePreset(): void {
        const presets = [5, 15, 25, 45];
        const at = presets.indexOf(root.presetMinutes);
        root.presetMinutes = presets[(at + 1) % presets.length];
        root.running = false;
        root.remainingMs = root.totalMs;
    }

    Timer {
        interval: 200
        repeat: true
        running: root.running
        onTriggered: {
            const left = root.deadline - Date.now();
            if (left <= 0) {
                root.remainingMs = 0;
                root.running = false;
            } else {
                root.remainingMs = left;
            }
        }
    }

    Item {
        id: stage

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: plate.top

        WidgetBackdrop {
            anchors.fill: parent
            night: true
            horizon: 0.88
            flat: 0.82
            ridge: 0.30
            fadeFrom: 0.78
            fadeColor: root.panelFill
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Theme.s3
            text: root.display(root.remainingMs)
            smoothText: true
            family: Theme.displayFont
            pixelSize: 56
            color: root.done ? Theme.alert : Theme.clockColor
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 3
        }

        PixelText {
            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.running ? "идёт" : (root.done ? "время вышло" : "пауза")
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.9)
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 1
        }
    }

    Rectangle {
        id: plate

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.plateHeight
        color: root.panelFill
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.plateHeight

        MeterBar {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theme.s3
            anchors.rightMargin: Theme.s3
            anchors.topMargin: Theme.s3
            height: 6
            value: root.totalMs > 0 ? root.remainingMs / root.totalMs : 0
            color: root.done ? Theme.alert : Theme.accent
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.s3
            spacing: Theme.s2

            PixelButton {
                width: 28
                height: 28
                icon: root.running ? "pause" : "play"
                onClicked: root.toggle()
            }

            PixelButton {
                width: 28
                height: 28
                icon: "restart"
                onClicked: root.reset()
            }

            PixelButton {
                width: 84
                height: 28
                text: root.presetMinutes + " мин"
                onClicked: root.cyclePreset()
            }
        }
    }
}
