import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// Weather postcard: place and a huge pixel temperature over a painted scene,
// then today's rain chart in a dark plate that the scene dithers into.
// Click or drag on the chart to step through the day: the scene, the
// description and the temperature follow the hour you picked.
Item {
    id: root

    readonly property var cur: Weather.current
    readonly property var hours: Array.isArray(Weather.hours) ? Weather.hours : []
    readonly property var astro: Weather.astronomy

    // -1 = live now; otherwise the slot the user picked on the chart.
    property int pickedSlot: -1
    readonly property int nowSlot: Math.max(0, Math.min(root.slots.length - 1,
        Math.floor(wallClock.date.getHours() / 3)))
    readonly property int activeSlot: root.pickedSlot >= 0 ? root.pickedSlot : root.nowSlot
    readonly property bool previewing: root.pickedSlot >= 0 && root.pickedSlot !== root.nowSlot
    readonly property var slot: root.slots.length > 0
        ? root.slots[Math.max(0, Math.min(root.slots.length - 1, root.activeSlot))]
        : null

    readonly property int shownTemp: {
        const temp = root.slot ? root.slot.temp : undefined;
        if (root.previewing && temp !== undefined)
            return Number(temp);
        return root.cur ? root.cur.temp : 0;
    }
    readonly property string shownDesc: {
        const desc = String(root.slot ? (root.slot.desc ?? "") : "");
        if (root.previewing && desc !== "")
            return desc;
        return root.cur ? root.cur.desc : (Weather.loading ? "обновляю…" : "нет данных");
    }
    readonly property string kind: root.previewing
        ? root.kindFor(root.slot ? Number(root.slot.code ?? 0) : 0)
        : root.kindFor(root.cur ? root.cur.code : 0)
    readonly property bool night: root.isNight(root.previewing ? root.hourOfActive() : -1)
    readonly property real progress: root.arcProgress(root.previewing ? root.hourOfActive() : -1)
    // How hard it actually rains or snows right now (0..1): the weather code
    // says the type, mm/h says the force, and the scene scales itself to it.
    readonly property real kindStrength: {
        if (root.previewing)
            return root.strengthFor(Number(root.slot ? root.slot.code : 0),
                Number(root.slot ? root.slot.precip : 0));
        if (!root.cur)
            return 0;
        return root.strengthFor(Number(root.cur.code ?? 0), Number(root.cur.precip ?? 0));
    }

    readonly property int stageHeight: Math.round(root.height * 0.66)
    readonly property color panelFill: Theme.widgetPlate
    // Eight three-hour slots; a flat row keeps the chart drawn before data lands.
    readonly property var slots: {
        if (root.hours.length > 0)
            return root.hours;
        const out = [];
        for (let i = 0; i < 8; i++)
            out.push({ hour: i * 3, chance: 0 });
        return out;
    }
    // Bars are drawn against the day's own peak, never below 30% chance, so a
    // quiet day still fills the chart instead of hugging zero.
    readonly property int peakChance: {
        let peak = 30;
        for (const s of root.slots) {
            const value = Number(s.chance ?? 0);
            if (value > peak)
                peak = value;
        }
        return peak;
    }

    function hourLabel(hour): string {
        const h = Number(hour);
        return (h < 10 ? "0" : "") + h + ":00";
    }

    function clockLabel(): string {
        const d = wallClock.date;
        const h = d.getHours();
        const m = d.getMinutes();
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    function hourOfActive(): real {
        return root.slot ? Number(root.slot.hour) : -1;
    }

    // 0..1 precipitation force: the wttr code sets the base (drizzle to
    // downpour) and mm/h pushes it further, so a 0.2 mm drizzle stays light
    // and an 8 mm/h rain fills the sky.
    function strengthFor(code: int, precip: real): real {
        const kind = root.kindFor(code);
        if (kind !== "rain" && kind !== "snow" && kind !== "storm")
            return 0;
        let base = 0.4;
        if ([263, 266, 281, 284, 176, 179, 182, 185, 317, 320, 323, 326,
                362, 365, 368].includes(code))
            base = 0.25;
        else if ([293, 296, 353, 329, 332].includes(code))
            base = 0.45;
        else if ([299, 302, 356, 335, 338, 371].includes(code))
            base = 0.65;
        else if ([305, 308, 359, 395].includes(code))
            base = 0.85;
        else if ([200, 386, 389, 227, 230].includes(code))
            base = 1.0;
        const mm = Math.max(0, Number(precip ?? 0));
        const wet = Math.max(0, Math.min(1, mm / 8));
        return Math.max(0.15, Math.min(1, Math.max(base, wet)));
    }

    function kindFor(code: int): string {
        if ([143, 152, 248, 260].includes(code))
            return "fog";
        if ([200, 386, 389, 392].includes(code))
            return "storm";
        switch (Weather.iconFor(code)) {
        case "sun": return "clear";
        case "rain": return "rain";
        case "snow": return "snow";
        default: return "cloud";
        }
    }

    // "09:19 AM" -> 9.32; -1 when wttr.in gave nothing usable.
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

    function hourNow(): real {
        const d = wallClock.date;
        return d.getHours() + d.getMinutes() / 60;
    }

    // atHour < 0 asks about right now, otherwise about that hour of today.
    function isNight(atHour: real): bool {
        const rise = root.parseClock(root.astro ? root.astro.sunrise : "");
        const set = root.parseClock(root.astro ? root.astro.sunset : "");
        const h = atHour >= 0 ? atHour : root.hourNow();
        if (rise < 0 || set < 0 || set <= rise)
            return h < 7 || h >= 19;
        return h < rise || h >= set;
    }

    // 0..1 across the sky for the sun or the moon at that hour.
    function arcProgress(atHour: real): real {
        const rise = root.parseClock(root.astro ? root.astro.sunrise : "");
        const set = root.parseClock(root.astro ? root.astro.sunset : "");
        const h = atHour >= 0 ? atHour : root.hourNow();
        if (rise < 0 || set < 0 || set <= rise)
            return 0.5;
        if (root.isNight(h)) {
            const span = Math.max(0.5, (24 - set) + rise);
            const t = h >= set ? h - set : (24 - set) + h;
            return Math.max(0, Math.min(1, t / span));
        }
        return Math.max(0, Math.min(1, (h - rise) / (set - rise)));
    }

    function pickSlot(index: int): void {
        root.pickedSlot = (index === root.nowSlot || index === root.pickedSlot) ? -1 : index;
    }

    // ---- scene and header --------------------------------------------------

    Item {
        id: stage

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.stageHeight

        WeatherScene {
            anchors.fill: parent
            kind: root.kind
            night: root.night
            progress: root.progress
            targetStrength: root.kindStrength
            fadeColor: root.panelFill
        }

        PixelText {
            id: tempText

            anchors.right: parent.right
            anchors.rightMargin: Theme.s4 + 8
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.cur || root.previewing ? String(root.shownTemp) : "–"
            smoothText: true
            family: Theme.displayFont
            pixelSize: 72
            color: Theme.clockColor
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 3
        }

        // The degree ring is drawn, not typed: Silkscreen's own glyph is too
        // small to read as the big pixel hoop the style asks for.
        PixelSprite {
            // The font carries wide side bearings, so the hoop is pulled
            // left into the digit and sits up top like a superscript.
            anchors.left: tempText.right
            anchors.leftMargin: -Theme.s3
            anchors.top: tempText.top
            anchors.topMargin: Math.round(tempText.height * 0.34)
            animated: false
            pixelSize: Theme.unit
            colors: ({ "#": Theme.clockColor })
            frames: [[
                "..######..",
                "..######..",
                "##......##",
                "##......##",
                "##......##",
                "##......##",
                "##......##",
                "##......##",
                "..######..",
                "..######.."
            ]]
        }

        PixelText {
            id: placeText

            anchors.left: parent.left
            anchors.leftMargin: Theme.s4
            anchors.right: tempText.left
            anchors.rightMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s3
            text: Weather.place !== "" ? Weather.place : (Weather.loading ? "…" : "")
            smoothText: true
            family: Theme.uiFont
            pixelSize: Theme.clock
            color: Theme.text
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        PixelText {
            id: descText

            anchors.left: placeText.left
            anchors.right: tempText.left
            anchors.rightMargin: Theme.s3
            anchors.top: placeText.bottom
            anchors.topMargin: Theme.s1
            text: root.shownDesc
            smoothText: true
            family: Theme.uiFont
            pixelSize: Theme.title
            color: Theme.alpha(Theme.text, 0.82)
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        PixelText {
            anchors.left: placeText.left
            anchors.right: tempText.left
            anchors.rightMargin: Theme.s3
            anchors.top: descText.bottom
            anchors.topMargin: Theme.s1
            text: {
                if (root.previewing)
                    return "в " + root.hourLabel(root.slot ? root.slot.hour : 0);
                if (!root.cur)
                    return Weather.error !== "" ? "сеть недоступна" : "";
                return "ощущ. " + root.cur.feels + "°";
            }
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.body
            color: Theme.alpha(Theme.text, 0.9)
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 1
        }
    }

    // ---- rain chart --------------------------------------------------------

    // Same plate colour the scene faded into, so there is no seam between them.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.top: stage.bottom
        color: root.panelFill
    }

    Item {
        id: panel

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.top: stage.bottom

        readonly property int padX: Theme.s4
        readonly property real slotW: (width - padX * 2) / Math.max(1, root.slots.length)
        readonly property int barW: Math.max(6, Math.min(28, Math.round(panel.slotW * 0.6)))
        readonly property int barsBottom: height - 22
        readonly property int maxBar: Math.max(8, panel.barsBottom - 68)

        function slotAt(px: real): int {
            const raw = Math.floor((px - panel.padX) / Math.max(1, panel.slotW));
            return Math.max(0, Math.min(root.slots.length - 1, raw));
        }

        // What the bars measure and what the chosen hour holds, in one line.
        PixelText {
            x: panel.padX
            y: Theme.s1
            text: {
                const chance = root.slot ? Number(root.slot.chance ?? 0) : 0;
                return (root.previewing ? "прогноз · " : "сейчас · ")
                    + root.shownTemp + "° · осадки " + chance + "%";
            }
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.85)
        }

        PixelText {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s4
            y: Theme.s1
            text: root.previewing ? "клик — назад" : "клик по часу"
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.alpha(Theme.text, 0.82)
        }

        // Rain chance per slot: past bars sit dimmed, the chosen one is lit.
        Repeater {
            model: root.slots

            Item {
                id: bar

                required property var modelData
                required property int index

                readonly property int value: Math.max(2, Math.round(
                    (Number(modelData.chance ?? 0) / root.peakChance) * panel.maxBar))
                readonly property bool lit: bar.index === root.activeSlot

                x: Math.round(panel.padX + bar.index * panel.slotW
                    + (panel.slotW - panel.barW) / 2)
                y: panel.barsBottom - bar.value
                width: panel.barW
                height: bar.value

                Behavior on y {
                    enabled: Theme.motion
                    NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutCubic }
                }

                Behavior on height {
                    enabled: Theme.motion
                    NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: Theme.unit
                    anchors.bottom: parent.bottom
                    color: bar.lit ? Theme.signal : Theme.cool
                    opacity: bar.index < root.nowSlot && !bar.lit ? 0.45 : 0.9

                    Behavior on color {
                        enabled: Theme.motion
                        ColorAnimation { duration: Theme.animMed }
                    }

                    Behavior on opacity {
                        enabled: Theme.motion
                        NumberAnimation { duration: Theme.animMed }
                    }
                }

                Rectangle {
                    x: Theme.unit
                    y: 0
                    width: parent.width - Theme.unit * 2
                    height: Theme.unit
                    color: bar.lit ? Theme.signal : Theme.cool
                    opacity: bar.index < root.nowSlot && !bar.lit ? 0.45 : 0.9

                    Behavior on color {
                        enabled: Theme.motion
                        ColorAnimation { duration: Theme.animMed }
                    }

                    Behavior on opacity {
                        enabled: Theme.motion
                        NumberAnimation { duration: Theme.animMed }
                    }
                }
            }
        }

        // Hour ticks under the chart: 00, 06, 12, 18.
        Repeater {
            model: root.slots

            PixelText {
                required property var modelData
                required property int index

                visible: index % 2 === 0
                x: Math.round(panel.padX + index * panel.slotW)
                width: Math.round(panel.slotW)
                y: panel.height - 18
                text: (modelData.hour < 10 ? "0" : "") + modelData.hour
                family: Theme.monoFont
                pixelSize: Theme.body
                color: Theme.alpha(Theme.text, index === root.activeSlot ? 1 : 0.75)
                horizontalAlignment: Text.AlignHCenter
            }
        }

        // Marker: hangs over the chosen bar (or walks with the clock when live).
        Item {
            id: nowMark

            readonly property real centre: root.previewing
                ? panel.padX + root.activeSlot * panel.slotW + panel.slotW / 2
                : panel.padX + (root.hourNow() / 3 + 0.5) * panel.slotW

            x: Math.round(nowMark.centre - width / 2)
            y: 34
            width: 32
            height: 32

            Behavior on x {
                enabled: Theme.motion
                NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutCubic }
            }

            PixelSprite {
                anchors.centerIn: parent
                animated: false
                pixelSize: Theme.unit
                colors: ({ "#": Theme.signal })
                frames: [[
                    "......####......",
                    "....########....",
                    "...##########...",
                    "..############..",
                    ".##############.",
                    ".##############.",
                    "################",
                    "################",
                    "################",
                    "################",
                    ".##############.",
                    ".##############.",
                    "..############..",
                    "...##########...",
                    "....########....",
                    "......####......"
                ]]
            }

            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -16
                text: root.previewing
                    ? root.hourLabel(root.slot ? root.slot.hour : 0)
                    : root.clockLabel()
                smoothText: true
                family: Theme.monoFont
                pixelSize: Theme.body
                color: Theme.signal
            }
        }

        // Scrubbing the chart: click picks an hour, drag slides through them,
        // right click (or the live slot) goes back to now.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.pickedSlot = -1;
                    return;
                }
                root.pickSlot(panel.slotAt(mouse.x));
            }

            onPositionChanged: mouse => {
                if (mouse.pressed && mouse.buttons & Qt.LeftButton)
                    root.pickedSlot = panel.slotAt(mouse.x);
            }
        }
    }

    // Wall clock for the marker and for the day/night arc; a minute is plenty.
    Timer {
        id: wallClock

        property date date: new Date()

        interval: 30000
        // Only while the card is actually on screen (hidden widget, hidden
        // layer, unopened settings page): a hidden postcard has no clock.
        running: root.visible
        repeat: true
        onTriggered: date = new Date()
    }
}
