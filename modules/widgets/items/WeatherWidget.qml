import Quickshell
import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// Weather postcard after the style of the pixel-art desktop weather widgets:
// a full-bleed scene under the city and the huge temperature, then a dark
// plate that carries the hourly readout, a day/night colour-coded bar chart
// with the condition glyph over the chosen hour, and a week strip below.
// Click or drag on the chart to step through the day; right click or the
// «к текущему» label goes back to the live reading.
Item {
    id: root

    readonly property var cur: Weather.current
    readonly property var hours: Array.isArray(Weather.hours) ? Weather.hours : []
    readonly property var astro: Weather.astronomy
    readonly property var forecast: {
        if (Array.isArray(Weather.daily7) && Weather.daily7.length > 0)
            return Weather.daily7;
        return Array.isArray(Weather.days) ? Weather.days : [];
    }

    // -1 = live now; otherwise the hour slot picked on the chart (0..23).
    property int pickedSlot: -1
    readonly property int nowSlot: Math.max(0, Math.min(23, wallClock.date.getHours()))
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

    readonly property int stageHeight: Math.max(120, root.height - root.panelHeight - root.weekHeight)
    readonly property int panelHeight: 140
    readonly property int weekHeight: 76
    readonly property color panelFill: Theme.widgetPlate

    // 24 hourly bars built from wttr.in's eight three-hour slots, so the
    // chart reads as the fine hourly strip the reference widgets use.
    readonly property var slots: {
        const src = root.hours;
        const out = [];
        if (src.length === 0) {
            for (let h = 0; h < 24; h++)
                out.push({ hour: h, chance: 0, precip: 0, temp: 0, code: 0, desc: "" });
            return out;
        }
        const lerp = (a, b, t) => a + (b - a) * t;
        for (let h = 0; h < 24; h++) {
            const idx = Math.max(0, Math.min(src.length - 1, Math.floor(h / 3)));
            const a = src[idx];
            const b = src[Math.max(0, Math.min(src.length - 1, idx + 1))];
            const t = (h % 3) / 3;
            const chance = Math.round(lerp(Number(a.chance ?? 0), Number(b.chance ?? 0), t));
            const temp = Math.round(lerp(Number(a.temp ?? 0), Number(b.temp ?? 0), t));
            const precip = lerp(Number(a.precip ?? 0), Number(b.precip ?? 0), t);
            const code = Number(t < 0.5 ? (a.code ?? 0) : (b.code ?? 0));
            out.push({
                hour: h,
                chance: chance,
                precip: precip,
                temp: temp,
                code: code,
                desc: String(a.desc ?? "")
            });
        }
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
    readonly property real precipNow: root.previewing
        ? Number(root.slot ? root.slot.precip ?? 0 : 0)
        : Number(root.cur ? root.cur.precip ?? 0 : 0)

    // Active condition glyph: clear -> sun/moon, cloud/fog -> cloud,
    // rain/storm -> rain, snow -> snow.
    readonly property string activeIcon: {
        if (root.kind === "clear")
            return root.night ? "moon" : "sun";
        if (root.kind === "rain" || root.kind === "storm")
            return "rain";
        if (root.kind === "snow")
            return "snow";
        return "cloud";
    }

    // Repaint the chart whenever a colour role in the palette changes.
    readonly property color repaintKey: Theme.plate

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

    function dateHourLabel(): string {
        const d = wallClock.date;
        const pad = n => (n < 10 ? "0" : "") + n;
        const hour = Number(root.slot ? root.slot.hour : 0);
        return pad(d.getDate()) + "." + pad(d.getMonth() + 1) + " " + root.hourLabel(hour);
    }

    function dayShort(date: string): string {
        if (date === "")
            return "";
        const pad = n => (n < 10 ? "0" : "") + n;
        const key = d => d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
        const now = wallClock.date;
        if (date === key(now))
            return "сегодня";
        const tomorrow = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
        if (date === key(tomorrow))
            return "завтра";
        const d = new Date(date + "T12:00:00");
        if (isNaN(d.getTime()))
            return date;
        return Weather.weekdays[d.getDay()];
    }

    function forecastIcon(entry): string {
        const kind = entry && entry.kind !== undefined
            ? String(entry.kind)
            : root.kindFor(Number(entry ? entry.code ?? 3 : 3));
        if (kind === "clear")
            return "sun";
        if (kind === "rain" || kind === "storm")
            return "rain";
        if (kind === "snow")
            return "snow";
        return "cloud";
    }

    function windText(): string {
        if (!root.cur)
            return "";
        const mps = Number(root.cur.wind ?? 0) / 3.6;
        return mps.toFixed(1) + " м/с " + String(root.cur.windDir ?? "");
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

    // Bar colour follows the condition and whether the hour is day or night,
    // like the reference widgets: warm for clear daylight, aqua for night and
    // rain, pale for snow, muted for fog.
    function barColor(index: int): string {
        const s = root.slots[index];
        const kind = root.kindFor(Number(s ? s.code ?? 0 : 0));
        const night = root.isNight(Number(s ? s.hour : 12));
        if (kind === "clear")
            return String(night
                ? Theme.accent
                : Theme.blend(String(Theme.text), String(Theme.signal), 0.38));
        if (kind === "rain" || kind === "storm")
            return String(Theme.blend(String(Theme.text), String(Theme.cool), 0.45));
        if (kind === "snow")
            return String(Theme.text);
        if (kind === "fog")
            return String(Theme.blend(String(Theme.text), String(Theme.muted), 0.4));
        return String(Theme.blend(String(Theme.text), String(Theme.accent), 0.35));
    }

    // Cloudy, foggy and snowy hours get a dithered bar; clear and wet ones
    // stay solid, matching the checker-textured bars in the reference.
    function barStyle(index: int): string {
        const s = root.slots[index];
        const kind = root.kindFor(Number(s ? s.code ?? 0 : 0));
        return kind === "cloud" || kind === "fog" || kind === "snow" ? "dither" : "solid";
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

        // Soft dark veil behind the title and the big temperature so the
        // text reads over bright day scenes, as in the reference cards.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 108
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.alpha(Theme.ink, 0.52) }
                GradientStop { position: 1.0; color: Theme.alpha(Theme.ink, 0.0) }
            }
        }

        PixelText {
            id: tempText

            anchors.right: parent.right
            anchors.rightMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.cur || root.previewing ? String(root.shownTemp) : "–"
            smoothText: true
            family: Theme.displayFont
            pixelSize: 76
            color: Theme.text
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
            colors: ({ "#": Theme.text })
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
            color: Theme.alpha(Theme.text, 0.86)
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
                if (root.previewing) {
                    const chance = Number(root.slot ? root.slot.chance ?? 0 : 0);
                    return "в " + root.hourLabel(root.slot ? root.slot.hour : 0)
                        + " · осадки " + chance + "%";
                }
                if (!root.cur)
                    return Weather.error !== "" ? "сеть недоступна" : "";
                return "ощущ. " + root.cur.feels + "° · " + root.windText();
            }
            smoothText: true
            family: Theme.monoFont
            pixelSize: Theme.body
            color: Theme.alpha(Theme.text, 0.9)
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 1
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    // ---- chart plate -------------------------------------------------------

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
        anchors.top: stage.bottom
        height: root.panelHeight

        readonly property int padX: Theme.s4
        readonly property real slotW: (width - padX * 2) / 24

        function slotAt(px: real): int {
            const raw = Math.floor((px - panel.padX) / Math.max(1, panel.slotW));
            return Math.max(0, Math.min(23, raw));
        }

        // Top row: chosen time on the left, its reading and a way back to
        // live on the right.
        PixelText {
            x: panel.padX
            y: 8
            text: root.previewing
                ? root.dateHourLabel()
                : "сейчас · " + root.clockLabel()
            smoothText: true
            family: Theme.monoFont
            pixelSize: 14
            color: Theme.text
        }

        PixelText {
            anchors.right: backChip.left
            anchors.rightMargin: Theme.s2
            y: 8
            text: root.shownTemp + "° · " + root.precipNow.toFixed(1) + " мм/ч"
            smoothText: true
            family: Theme.monoFont
            pixelSize: 14
            color: Theme.alpha(Theme.text, 0.80)
        }

        // Pill button back to the live reading, like the reference cards.
        Rectangle {
            id: backChip

            anchors.right: parent.right
            anchors.rightMargin: panel.padX
            y: 5
            width: backLabel.implicitWidth + Theme.s3 * 2
            height: 22
            radius: 4
            color: root.previewing
                ? Theme.raised
                : Theme.alpha(Theme.line, 0.22)

            PixelText {
                id: backLabel

                anchors.centerIn: parent
                text: "к текущему"
                family: Theme.monoFont
                pixelSize: 12
                color: root.previewing ? Theme.text : Theme.muted
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pickedSlot = -1
            }
        }

        // Condition glyph + the scrubbing arrow float over the chosen hour.
        Item {
            id: marker

            readonly property real centre: panel.padX
                + (root.activeSlot + 0.5) * panel.slotW

            width: 40
            height: 50
            y: 20
            x: Math.round(Math.max(4, Math.min(panel.width - width - 4,
                marker.centre - marker.width / 2)))

            Behavior on x {
                enabled: Theme.motion
                NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutCubic }
            }

            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                text: root.previewing
                    ? root.hourLabel(root.slot ? root.slot.hour : 0)
                    : "сейчас"
                family: Theme.monoFont
                pixelSize: 12
                color: Theme.alpha(Theme.text, 0.92)
            }

            PixelIcon {
                id: markerIcon

                anchors.horizontalCenter: parent.horizontalCenter
                y: 16
                name: root.activeIcon
                color: Theme.text
                accent: Theme.accent
                pixelSize: 4
            }
        }

        // Hourly bars: colour and dither pattern follow the weather of that
        // hour, the chosen hour is lifted and lit.
        Item {
            id: chartArea

            x: panel.padX
            y: 52
            width: parent.width - panel.padX * 2
            height: 68

            Canvas {
                id: chartCanvas

                anchors.fill: parent
                antialiasing: false
                renderTarget: Canvas.Image

                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const n = root.slots.length;
                    if (n === 0 || width < 8 || height < 8)
                        return;
                    const slotW = width / n;
                    const unit = Theme.unit;
                    const barCols = Math.max(3, Math.min(7,
                        Math.floor(slotW * 0.62 / unit)));
                    const barW = barCols * unit;
                    const base = height - 2;
                    const maxCells = Math.max(6, Math.floor((base - 14) / unit));
                    const peak = Math.max(1, root.peakChance);
                    for (let i = 0; i < n; i++) {
                        const s = root.slots[i];
                        const value = Math.max(0, Math.min(1,
                            Number(s.chance ?? 0) / peak));
                        const cells = Math.max(4,
                            Math.round((0.35 + 0.65 * value) * maxCells));
                        const bx = Math.round(i * slotW + (slotW - barW) / 2);
                        const by = base - cells * unit;
                        const active = i === root.activeSlot;
                        let color = root.barColor(i);
                        if (active)
                            color = Theme.blend(String(color), String(Theme.text), 0.30);
                        let alpha = active ? 1 : (i < root.nowSlot ? 0.62 : 0.86);
                        if (root.previewing && !active)
                            alpha *= 0.88;
                        ctx.globalAlpha = alpha;
                        ctx.fillStyle = String(color);
                        if (root.barStyle(i) === "dither") {
                            for (let r = 0; r < cells; r++) {
                                for (let c = 0; c < barCols; c++) {
                                    if (r < 2 && (c === 0 || c === barCols - 1))
                                        continue;
                                    if (((r + c) & 1) === 0)
                                        ctx.fillRect(bx + c * unit, by + r * unit, unit, unit);
                                }
                            }
                        } else {
                            ctx.fillRect(bx + unit, by, barW - unit * 2,
                                unit * Math.min(2, cells));
                            if (cells > 2)
                                ctx.fillRect(bx, by + unit * 2, barW, (cells - 2) * unit);
                        }
                        if (active) {
                            ctx.fillStyle = String(Theme.text);
                            ctx.fillRect(bx + unit, by, barW - unit * 2, unit);
                        }
                    }
                    ctx.globalAlpha = 1;
                }
            }

            MouseArea {
                id: chartMouse

                property bool scrubbed: false

                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onPressed: scrubbed = false

                onPositionChanged: mouse => {
                    if (!(chartMouse.pressed && (mouse.buttons & Qt.LeftButton)))
                        return;
                    const index = panel.slotAt(mouse.x + chartArea.x);
                    if (root.pickedSlot !== index) {
                        root.pickedSlot = index;
                        scrubbed = true;
                    }
                }


                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        root.pickedSlot = -1;
                        return;
                    }
                    if (scrubbed) {
                        scrubbed = false;
                        return;
                    }
                    root.pickSlot(panel.slotAt(mouse.x + chartArea.x));
                }

                onReleased: {
                    if (scrubbed && root.pickedSlot === root.nowSlot)
                        root.pickedSlot = -1;
                }
            }
        }

        // Axis ticks: 00, 06, 12, 18 under the bars.
        Item {
            y: 122
            x: 0
            width: parent.width
            height: 16

            Repeater {
                model: [0, 6, 12, 18]

                PixelText {
                    required property var modelData

                    x: Math.round(panel.padX + (Number(modelData) + 0.5) * panel.slotW - 20)
                    width: 40
                    text: (modelData < 10 ? "0" : "") + modelData
                    family: Theme.monoFont
                    pixelSize: Theme.body
                    color: Theme.alpha(Theme.text,
                        modelData === Math.floor(root.activeSlot / 6) * 6 ? 1 : 0.62)
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    // ---- week strip --------------------------------------------------------

    Item {
        id: week

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: panel.bottom
        anchors.bottom: parent.bottom

        Rectangle {
            x: Theme.s4
            y: 0
            width: parent.width - Theme.s4 * 2
            height: 1
            color: Theme.alpha(Theme.line, 0.4)
        }

        Item {
            id: weekRow

            x: Theme.s4
            y: 0
            width: parent.width - Theme.s4 * 2
            height: parent.height

            Repeater {
                model: root.forecast

                Item {
                    id: dayCell

                    required property var modelData
                    required property int index

                    readonly property var entry: modelData
                    readonly property int shade: Math.round(Number(entry.min ?? 0))
                    readonly property int shine: Math.round(Number(entry.max ?? 0))

                    x: Math.round(dayCell.index * (weekRow.width / Math.max(1, root.forecast.length)))
                    y: 0
                    width: weekRow.width / Math.max(1, root.forecast.length)
                    height: weekRow.height

                    PixelText {
                        x: 0
                        y: 10
                        width: parent.width
                        text: root.dayShort(String(dayCell.entry.date ?? ""))
                        family: Theme.monoFont
                        pixelSize: 12
                        color: Theme.alpha(Theme.text, dayCell.index === 0 ? 1 : 0.72)
                        horizontalAlignment: Text.AlignHCenter
                    }

                    PixelIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 28
                        name: root.forecastIcon(dayCell.entry)
                        color: Theme.text
                        accent: Theme.accent
                        pixelSize: 3
                    }

                    PixelText {
                        anchors.right: parent.horizontalCenter
                        anchors.rightMargin: 3
                        y: 56
                        text: dayCell.shine + "°"
                        family: Theme.monoFont
                        pixelSize: 13
                        color: Theme.text
                    }

                    PixelText {
                        anchors.left: parent.horizontalCenter
                        anchors.leftMargin: 3
                        y: 56
                        text: dayCell.shade + "°"
                        family: Theme.monoFont
                        pixelSize: 13
                        color: Theme.alpha(Theme.text, 0.62)
                    }
                }
            }
        }
    }

    // Repaint hooks for the canvas: it reads root state from JS instead of
    // bindings, so changes have to invalidate it by hand.
    Connections {
        target: root

        function onActiveSlotChanged(): void { chartCanvas.requestPaint(); }
        function onSlotsChanged(): void { chartCanvas.requestPaint(); }
        function onNowSlotChanged(): void { chartCanvas.requestPaint(); }
        function onPreviewingChanged(): void { chartCanvas.requestPaint(); }
        function onRepaintKeyChanged(): void { chartCanvas.requestPaint(); }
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
