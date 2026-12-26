import Quickshell
import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// Sun card in the postcard style: the sun (or the moon at night) rides its
// arc over the ridge, and the plate underneath carries the daylight bar with
// sunrise and sunset from the weather service's wttr.in astronomy block.
Item {
    id: root

    readonly property var astro: Weather.astronomy
    readonly property real rise: root.parseMinutes(root.astro ? root.astro.sunrise : "")
    readonly property real set: root.parseMinutes(root.astro ? root.astro.sunset : "")
    readonly property real dayLength: root.set > root.rise ? root.set - root.rise : 0
    readonly property bool hasTimes: root.rise >= 0 && root.set >= 0 && root.dayLength > 0
    readonly property color panelFill: Theme.widgetPlate
    readonly property int plateHeight: 64

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property real nowMinutes: clock.date.getHours() * 60 + clock.date.getMinutes()
    readonly property real progress: {
        if (root.dayLength <= 0)
            return 0;
        return Math.max(0, Math.min(1, (root.nowMinutes - root.rise) / root.dayLength));
    }
    readonly property bool night: root.hasTimes
        && (root.nowMinutes < root.rise || root.nowMinutes >= root.set)

    function parseMinutes(value: string): real {
        const m = /^(\d{1,2}):(\d{2})\s*(AM|PM)?$/i.exec(String(value).trim());
        if (!m)
            return -1;
        let h = parseInt(m[1], 10);
        const min = parseInt(m[2], 10);
        const ap = (m[3] ?? "").toUpperCase();
        if (ap === "AM") {
            if (h === 12)
                h = 0;
        } else if (ap === "PM") {
            if (h < 12)
                h += 12;
        }
        return h * 60 + min;
    }

    function clockText(minutes: real): string {
        if (minutes < 0)
            return "—";
        const h = Math.floor(minutes / 60);
        const m = Math.floor(minutes % 60);
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    function duration(minutes: real): string {
        const total = Math.max(0, Math.round(minutes));
        const h = Math.floor(total / 60);
        const m = total % 60;
        if (h > 0)
            return h + " ч " + (m < 10 ? "0" + m : m) + " мин";
        return m + " мин";
    }

    function remainingText(): string {
        if (!root.hasTimes)
            return "";
        if (root.nowMinutes < root.rise)
            return "до восхода " + root.duration(root.rise - root.nowMinutes);
        if (root.nowMinutes >= root.set)
            return "ночь";
        return "до заката " + root.duration(root.set - root.nowMinutes);
    }

    // At night the moon takes the same arc: its own span is sunset..sunrise.
    readonly property real nightProgress: {
        if (!root.hasTimes)
            return 0.5;
        const span = (1440 - root.set) + root.rise;
        if (span <= 0)
            return 0.5;
        const t = root.nowMinutes >= root.set
            ? root.nowMinutes - root.set
            : (1440 - root.set) + root.nowMinutes;
        return Math.max(0, Math.min(1, t / span));
    }

    Item {
        id: stage

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: plate.top

        WidgetBackdrop {
            anchors.fill: parent
            night: root.night
            horizon: 0.70
            flat: 0.62
            ridge: 0.55
            fadeFrom: 0.78
            sunProgress: root.night ? root.nightProgress : root.progress
            moon: root.night
            fadeColor: root.panelFill
        }

        PixelText {
            id: title

            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: "солнце"
            family: Theme.uiFont
            pixelSize: Theme.clock
            color: Theme.text
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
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

        PixelText {
            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.hasTimes ? root.remainingText() : "нет данных"
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.85)
        }

        PixelText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.hasTimes ? "день " + root.duration(root.dayLength) : ""
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.8)
        }

        MeterBar {
            id: bar

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Theme.s3
            anchors.rightMargin: Theme.s3
            anchors.topMargin: 28
            height: 6
            value: root.hasTimes ? root.progress : 0
            color: Theme.signal
        }

        Rectangle {
            visible: root.hasTimes
            width: 6
            height: 10
            y: bar.y - Theme.unit
            x: bar.x + Math.round((bar.width - width) * root.progress / Theme.unit) * Theme.unit
            color: Theme.clockColor

            Behavior on x {
                enabled: Theme.motion
                NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutCubic }
            }
        }

        PixelText {
            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.s2
            text: "восход " + root.clockText(root.rise)
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
        }

        PixelText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s3
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.s2
            text: "закат " + root.clockText(root.set)
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.text
        }
    }
}
