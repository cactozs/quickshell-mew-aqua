import QtQuick
import "../../theme"

// Shared pixel backdrop for the desktop widgets: a dithered sky that sinks
// into the dark plate at the bottom, an optional ridge and lake on the
// horizon, and the sun or moon on its arc. Same language as the weather
// postcard, so the whole desktop reads as one set.
Item {
    id: root

    property bool night: false
    // Fraction of the height where the land starts.
    property real horizon: 0.66
    property bool water: true
    // Land silhouettes: 0 = none, 1 = rolling hills. `ridge` scales how tall
    // the mountains climb, so short cards keep their header text on flat sky.
    property real hills: 1
    property real ridge: 1
    // -1 hides the body, 0..1 puts the sun or moon on its arc.
    property real sunProgress: -1
    property bool moon: false
    // How high the body climbs above the horizon, and where it sits on it.
    property real arcHeight: 0.52
    property real arcTop: 0.86
    // Share of the height covered by a dithered dark veil behind the header
    // text, so small cards stay readable over the painted scene.
    property real scrim: 0
    // Where the dissolve into the plate starts, as a share of the height.
    property real fadeFrom: 0.58
    // Share of the horizon that stays flat dark, so header text stays readable.
    property real flat: 0.62
    property color fadeColor: Theme.widgetPlate
    property int cell: Theme.unit

    readonly property var pal: {
        const deep = String(Theme.paintInk);
        const plate = String(Theme.plate);
        const acc = String(Theme.accent);
        const light = String(Theme.text);
        // The painted night only belongs to the dark theme: on paper the
        // scene stays light, otherwise dark text lands on a dark sky.
        if (root.night && !Theme.light) {
            return {
                sky0: Theme.blend(deep, plate, 0.25),
                sky1: Theme.blend(deep, plate, 0.60),
                sky2: Theme.blend(plate, acc, 0.20),
                sky3: Theme.blend(plate, acc, 0.42),
                ridge: Theme.blend(deep, plate, 0.18),
                ridgeLit: Theme.blend(plate, acc, 0.36),
                hill: Theme.blend(deep, plate, 0.42),
                hillLit: Theme.blend(plate, acc, 0.50),
                water: Theme.blend(deep, acc, 0.16),
                waterLit: Theme.blend(acc, light, 0.20),
                body: light,
                bodyDim: Theme.blend(light, acc, 0.40),
                glow: Theme.blend(light, acc, 0.60),
                ink: String(Theme.paintInk)
            };
        }
        return {
            sky0: Theme.blend(acc, plate, 0.70),
            sky1: Theme.blend(acc, plate, 0.45),
            sky2: Theme.blend(acc, light, 0.25),
            sky3: Theme.blend(light, plate, 0.35),
            ridge: Theme.blend(acc, deep, 0.55),
            ridgeLit: Theme.blend(acc, light, 0.30),
            hill: Theme.blend(acc, deep, 0.78),
            hillLit: Theme.blend(acc, plate, 0.40),
            water: Theme.blend(acc, deep, 0.30),
            waterLit: Theme.blend(light, acc, 0.25),
            body: Theme.light ? Theme.blend(String(Theme.plate), "white", 0.6) : Theme.blend(light, "white", 0.25),
            bodyDim: Theme.blend(acc, plate, 0.35),
            glow: Theme.blend(light, "white", 0.10),
            ink: String(Theme.paintInk)
        };
    }

    readonly property var bayer: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

    onNightChanged: canvas.requestPaint()
    onHorizonChanged: canvas.requestPaint()
    onWaterChanged: canvas.requestPaint()
    onHillsChanged: canvas.requestPaint()
    onRidgeChanged: canvas.requestPaint()
    onSunProgressChanged: canvas.requestPaint()

    // The sun and moon glide along the arc instead of hopping minute by minute.
    Behavior on sunProgress {
        enabled: Theme.motion
        NumberAnimation { duration: Theme.animSlow + 400; easing.type: Easing.OutCubic }
    }
    onMoonChanged: canvas.requestPaint()
    onArcHeightChanged: canvas.requestPaint()
    onArcTopChanged: canvas.requestPaint()
    onFlatChanged: canvas.requestPaint()
    onScrimChanged: canvas.requestPaint()
    onFadeFromChanged: canvas.requestPaint()
    onFadeColorChanged: canvas.requestPaint()
    onCellChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    function prand(i: real): real {
        const v = Math.sin(i * 12.9898 + 4.1414) * 43758.5453;
        return v - Math.floor(v);
    }

    function ridgeTop(x: int, cols: int, horizon: int, seed: real): int {
        const peaks = [[0.16, 0.46], [0.40, 0.62], [0.70, 0.34], [0.92, 0.44]];
        let h = 0.10;
        for (const peak of peaks) {
            const d = (x / cols - peak[0]) / 0.17;
            const height = seed > 0 ? peak[1] * (0.6 + seed * 0.5) : peak[1];
            h = Math.max(h, height * Math.exp(-d * d));
        }
        return Math.max(0, Math.round(horizon - h * horizon * root.ridge));
    }

    function paintSky(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const tones = [root.pal.sky0, root.pal.sky1, root.pal.sky2, root.pal.sky3];
        for (let y = 0; y < horizon; y++) {
            const raw = horizon <= 1 ? 0 : y / (horizon - 1);
            // Top half stays flat dark: the hero numbers sit there.
            const t = Math.max(0, (raw - root.flat) / Math.max(0.05, 1 - root.flat));
            const f = t * (tones.length - 1);
            const i0 = Math.min(tones.length - 1, Math.floor(f));
            const i1 = Math.min(tones.length - 1, i0 + 1);
            const mix = f - i0;
            ctx.fillStyle = tones[i0];
            ctx.fillRect(0, y * s, cols * s, s);
            if (mix > 0.18) {
                const dense = mix > 0.62;
                ctx.fillStyle = tones[i1];
                for (let x = (y & 1); x < cols; x += 2) {
                    if (dense || (x & 2) === 0)
                        ctx.fillRect(x * s, y * s, s, s);
                }
            }
        }
    }

    function paintRidge(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ridge;
        for (let x = 0; x < cols; x++) {
            const top = root.ridgeTop(x, cols, horizon, 0);
            ctx.fillRect(x * s, top * s, s, (horizon - top) * s);
        }
        ctx.fillStyle = root.pal.ridgeLit;
        for (let x = 0; x < cols; x++) {
            const top = root.ridgeTop(x, cols, horizon, 0);
            if (((x + top) & 1) === 0)
                ctx.fillRect(x * s, (top + 2) * s, s, s);
        }
    }

    function paintHills(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const tops = [];
        for (let x = 0; x < cols; x++) {
            const t = x / cols;
            const h = 0.045 + 0.030 * Math.sin(t * 6.3 + 0.7)
                + 0.018 * Math.sin(t * 15.1 + 2.1) + 0.010 * Math.sin(t * 31.7);
            tops.push(Math.round(horizon - h * horizon * 1.7 * root.hills * root.ridge));
        }
        ctx.fillStyle = root.pal.hill;
        for (let x = 0; x < cols; x++)
            ctx.fillRect(x * s, tops[x] * s, s, (horizon - tops[x]) * s);
        ctx.fillStyle = root.pal.hillLit;
        for (let x = 0; x < cols; x++) {
            if (((x + tops[x]) & 1) === 0)
                ctx.fillRect(x * s, tops[x] * s, s, s);
            else if (((x + tops[x]) & 3) === 0)
                ctx.fillRect(x * s, (tops[x] + 1) * s, s, s);
        }
    }

    function paintWater(ctx, cols: int, rows: int, horizon: int): void {
        const s = root.cell;
        const depth = rows - horizon;
        if (depth <= 0)
            return;
        ctx.fillStyle = root.pal.water;
        ctx.fillRect(0, horizon * s, cols * s, depth * s);
        ctx.fillStyle = root.pal.waterLit;
        const lines = Math.max(2, Math.round(depth * 0.5));
        for (let r = 0; r < lines; r++) {
            const y = horizon + 1 + r * 2;
            if (y >= rows)
                break;
            const count = Math.max(2, Math.round(cols / (12 + r * 2)));
            for (let i = 0; i < count; i++) {
                const x = Math.floor(root.prand(r * 5.7 + i * 3.1) * cols);
                const len = 1 + Math.floor(root.prand(r * 2.3 + i) * 2);
                ctx.fillRect(x * s, y * s, len * s, s);
            }
        }
    }

    function paintBody(ctx, cols: int, horizon: int): void {
        if (root.sunProgress < 0)
            return;
        const s = root.cell;
        const r = Math.max(4, Math.round(horizon * 0.15));
        const p = Math.max(0, Math.min(1, root.sunProgress));
        const cx = Math.round(cols * (0.14 + 0.72 * p));
        const cy = Math.round(horizon * root.arcTop - Math.sin(Math.PI * p) * horizon * root.arcHeight);
        if (!root.moon) {
            ctx.fillStyle = root.pal.glow;
            for (let y = -r - 3; y <= r + 3; y++) {
                for (let x = -r - 3; x <= r + 3; x++) {
                    const d = Math.sqrt(x * x + y * y);
                    if (d > r + 0.6 && d <= r + 3 && ((x + y) & 1) === 0)
                        ctx.fillRect((cx + x) * s, (cy + y) * s, s, s);
                }
            }
        }
        ctx.fillStyle = root.pal.body;
        for (let y = -r; y <= r; y++) {
            const w = Math.floor(Math.sqrt(Math.max(0, r * r - y * y)));
            ctx.fillRect(Math.round((cx - w) * s), Math.round((cy + y) * s), (w * 2 + 1) * s, s);
        }
        if (Theme.light) {
            // On paper the disc is pale, so it gets an ink rim to stay visible
            // against the hills.
            ctx.fillStyle = root.pal.ink;
            for (let y = -r - 1; y <= r + 1; y++) {
                const w = Math.floor(Math.sqrt(Math.max(0, (r + 1) * (r + 1) - y * y)));
                ctx.fillRect(Math.round((cx - w) * s), Math.round((cy + y) * s), s, s);
                if (w > 0)
                    ctx.fillRect(Math.round((cx + w - 1) * s), Math.round((cy + y) * s), s, s);
            }
            ctx.fillStyle = root.pal.body;
            for (let y = -r; y <= r; y++) {
                const w = Math.floor(Math.sqrt(Math.max(0, r * r - y * y)));
                ctx.fillRect(Math.round((cx - w) * s), Math.round((cy + y) * s), (w * 2 + 1) * s, s);
            }
        }
        if (root.moon) {
            ctx.fillStyle = root.pal.bodyDim;
            const spots = [[-0.3, -0.2, 0.22], [0.3, 0.15, 0.26], [-0.05, 0.42, 0.16]];
            for (const spot of spots) {
                const rr = Math.max(1, Math.round(r * spot[2]));
                const px = Math.round(cx + spot[0] * r);
                const py = Math.round(cy + spot[1] * r);
                ctx.fillRect((px - rr) * s, (py - rr) * s, (rr * 2 + 1) * s, s);
                ctx.fillRect((px - rr) * s, (py + rr) * s, (rr * 2 + 1) * s, s);
            }
        }
    }

    // Dithered dark veil over the header: density falls off row by row.
    function paintScrim(ctx, cols: int, rows: int): void {
        const s = root.cell;
        const y1 = Math.round(rows * root.scrim);
        if (y1 <= 0)
            return;
        ctx.fillStyle = root.pal.ink;
        const solid = Math.round(y1 * 0.74);
        for (let y = 0; y < y1; y++) {
            const t = y < solid ? 1 : 1 - (y - solid) / Math.max(1, y1 - solid);
            for (let x = 0; x < cols; x++) {
                if (t >= 1) {
                    ctx.fillRect(x * s, y * s, s, s);
                    continue;
                }
                const th = root.bayer[(y & 3) * 4 + (x & 3)] / 16;
                if (th < t)
                    ctx.fillRect(x * s, y * s, s, s);
            }
        }
    }

    function paintFade(ctx, cols: int, rows: int, from: real, to: real): void {
        const s = root.cell;
        const y0 = Math.round(rows * from);
        const y1 = Math.round(rows * to);
        const span = Math.max(1, y1 - y0);
        ctx.fillStyle = root.fadeColor;
        for (let y = y0; y < y1; y++) {
            const t = (y - y0 + 1) / span;
            for (let x = 0; x < cols; x++) {
                if (t > 0.97) {
                    ctx.fillRect(x * s, y * s, s, s);
                    continue;
                }
                const th = root.bayer[(y & 3) * 4 + (x & 3)] / 16;
                if (th < t)
                    ctx.fillRect(x * s, y * s, s, s);
            }
        }
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: false
        renderTarget: Canvas.Image

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const s = root.cell;
            const cols = Math.ceil(width / s);
            const rows = Math.ceil(height / s);
            if (cols < 8 || rows < 8)
                return;
            const horizon = Math.round(rows * root.horizon);

            root.paintSky(ctx, cols, horizon);
            root.paintScrim(ctx, cols, rows);
            if (root.hills > 0) {
                root.paintRidge(ctx, cols, horizon);
                root.paintHills(ctx, cols, horizon);
            }
            root.paintBody(ctx, cols, horizon);
            if (root.water && horizon < rows)
                root.paintWater(ctx, cols, rows, horizon);
            root.paintFade(ctx, cols, rows, root.fadeFrom, 0.99);
        }
    }
}
