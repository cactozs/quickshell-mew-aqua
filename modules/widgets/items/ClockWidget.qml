import Quickshell
import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// Big pixel clock in the postcard style: weekday and date on the left, the
// huge pixel time on the right over the sky, and the plate underneath carries
// the weather line and how much of the year has gone.
Item {
    id: root

    readonly property var weekdays: [
        "воскресенье", "понедельник", "вторник", "среда",
        "четверг", "пятница", "суббота"
    ]
    readonly property var months: [
        "января", "февраля", "марта", "апреля", "мая", "июня",
        "июля", "августа", "сентября", "октября", "ноября", "декабря"
    ]
    readonly property color panelFill: Theme.blend(String(Theme.shadow), String(Theme.plate), 0.30)
    readonly property int plateHeight: 48

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property string timeText: Qt.formatDateTime(clock.date,
        Settings.clock24h ? "HH:mm" : "h:mm AP")
    readonly property string weekdayText: root.weekdays[clock.date.getDay()]
    readonly property string dateText: clock.date.getDate() + " " + root.months[clock.date.getMonth()]

    // Day of the year, for the thin progress bar on the plate.
    readonly property int dayOfYear: {
        const d = clock.date;
        const start = new Date(d.getFullYear(), 0, 0);
        return Math.floor((d - start) / 86400000);
    }
    readonly property int daysInYear: {
        const y = clock.date.getFullYear();
        return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0 ? 366 : 365;
    }

    // The sky behind the clock follows the real sun: sun by day, moon by night.
    readonly property real rise: root.parseClock(Weather.astronomy ? Weather.astronomy.sunrise : "")
    readonly property real set: root.parseClock(Weather.astronomy ? Weather.astronomy.sunset : "")
    readonly property real hourNow: clock.date.getHours() + clock.date.getMinutes() / 60
    readonly property bool night: root.rise < 0 || root.set <= root.rise
        ? (root.hourNow < 7 || root.hourNow >= 19)
        : (root.hourNow < root.rise || root.hourNow >= root.set)
    readonly property real arc: {
        if (root.rise < 0 || root.set <= root.rise)
            return 0.5;
        if (root.night) {
            const span = Math.max(0.5, (24 - root.set) + root.rise);
            const t = root.hourNow >= root.set
                ? root.hourNow - root.set
                : (24 - root.set) + root.hourNow;
            return Math.max(0, Math.min(1, t / span));
        }
        return Math.max(0, Math.min(1, (root.hourNow - root.rise) / (root.set - root.rise)));
    }

    function parseClock(value: string): real {
        const m = /^(\d{1,2}):(\d{2})\s*(AM|PM)?$/i.exec(String(value ?? "").trim());
        if (!m)
            return -1;
        let h = Number(m[1]);
        const min = Number(m[2]);
        const ap = (m[3] ?? "").toUpperCase();
        if (ap === "PM" && h < 12)
            h += 12;
        if (ap === "AM" && h === 12)
            h = 0;
        return h + min / 60;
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
            horizon: 0.72
            sunProgress: root.arc
            moon: root.night
            arcHeight: 0.12
            arcTop: 0.95
            fadeColor: root.panelFill
        }

        PixelText {
            id: title

            anchors.left: parent.left
            anchors.leftMargin: Theme.s4
            anchors.top: parent.top
            anchors.topMargin: Theme.s3
            text: root.weekdayText
            family: Theme.uiFont
            pixelSize: Theme.clock
            color: Theme.text
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
        }

        PixelText {
            anchors.left: title.left
            anchors.top: title.bottom
            anchors.topMargin: Theme.s1
            text: root.dateText
            family: Theme.uiFont
            pixelSize: Theme.title
            color: Theme.alpha(Theme.text, 0.82)
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
        }

        PixelText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s4
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.timeText
            family: Theme.displayFont
            pixelSize: Theme.hero
            color: Theme.clockColor
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 3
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
            anchors.leftMargin: Theme.s4
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: {
                if (!Weather.hasData || !Weather.current)
                    return "погода недоступна";
                return "погода · " + Weather.current.temp + "° · " + Weather.current.desc;
            }
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.85)
            elide: Text.ElideRight
            width: parent.width - Theme.s4 * 2
            maximumLineCount: 1
        }

        PixelText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s4
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.s2
            text: "год " + Math.round(root.dayOfYear / root.daysInYear * 100) + "%"
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.75)
        }

        MeterBar {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.s4
            anchors.rightMargin: Theme.s4
            anchors.bottomMargin: Theme.s1
            height: 4
            value: root.dayOfYear / root.daysInYear
            color: Theme.accent
        }
    }
}
