import QtQuick
import "../../theme"

// Pixel-art weather postcard: checker-dithered sky, sun or moon on its arc,
// two ridges of hills, a cabin with lit windows on the lake, firs, rain rings
// on the water, and the bottom of the scene fading into the chart plate.
// Everything is painted once into a Canvas on the Theme.unit grid, so it stays
// crisp, costs nothing per frame and follows the wallpaper palette.
Item {
    id: root

    // clear | cloud | rain | snow | fog | storm
    property string kind: "fog"
    property bool night: false
    // 0..1 of the way across the sky: sun through the day, moon through the night.
    property real progress: 0.5
    property int cell: Theme.unit
    // The chart plate colour: the scene dithers into it at the bottom edge.
    property color fadeColor: Theme.blend(String(Theme.shadow), String(Theme.plate), 0.30)

    readonly property var pal: {
        const deep = String(Theme.p.deepest);
        const plate = String(Theme.plate);
        const acc = String(Theme.accent);
        const light = String(Theme.text);
        if (root.night) {
            return {
                sky0: Theme.blend(deep, plate, 0.25),
                sky1: Theme.blend(deep, plate, 0.60),
                sky2: Theme.blend(plate, acc, 0.20),
                sky3: Theme.blend(plate, acc, 0.42),
                ridge: Theme.blend(deep, plate, 0.40),
                ridgeLit: Theme.blend(plate, acc, 0.30),
                hill: Theme.blend(deep, plate, 0.62),
                hillLit: Theme.blend(plate, acc, 0.22),
                water: Theme.blend(deep, acc, 0.16),
                waterLit: Theme.blend(acc, light, 0.20),
                cloud: Theme.blend(plate, acc, 0.18),
                dust: Theme.blend(light, acc, 0.30),
                body: light,
                bodyDim: Theme.blend(light, acc, 0.40),
                glow: Theme.blend(light, acc, 0.60),
                wall: Theme.blend(plate, acc, 0.45),
                ink: deep,
                warm: String(Theme.signal)
            };
        }
        return {
            sky0: Theme.blend(acc, plate, 0.70),
            sky1: Theme.blend(acc, plate, 0.45),
            sky2: Theme.blend(acc, light, 0.25),
            sky3: Theme.blend(light, plate, 0.35),
            ridge: Theme.blend(acc, deep, 0.40),
            ridgeLit: Theme.blend(acc, plate, 0.25),
            hill: Theme.blend(acc, deep, 0.60),
            hillLit: Theme.blend(acc, plate, 0.20),
            water: Theme.blend(acc, deep, 0.30),
            waterLit: Theme.blend(light, acc, 0.25),
            cloud: Theme.blend(light, plate, 0.30),
            dust: Theme.blend(light, acc, 0.40),
            body: Theme.blend(light, "white", 0.25),
            bodyDim: Theme.blend(acc, plate, 0.35),
            glow: Theme.blend(light, "white", 0.10),
            wall: Theme.blend(light, plate, 0.30),
            ink: deep,
            warm: String(Theme.signal)
        };
    }

    // Ordered 4x4 dither: turns a plain rectangle into a graded fade.
    readonly property var bayer: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

    onKindChanged: canvas.requestPaint()
    onNightChanged: canvas.requestPaint()
    onProgressChanged: canvas.requestPaint()
    onCellChanged: canvas.requestPaint()
    onFadeColorChanged: canvas.requestPaint()

    // Deterministic noise: the scene must look the same on every repaint.
    function prand(i: real): real {
        const v = Math.sin(i * 12.9898 + 4.1414) * 43758.5453;
        return v - Math.floor(v);
    }

    function ridgeTop(x: int, cols: int, horizon: int): int {
        const peaks = [[0.16, 0.46], [0.40, 0.62], [0.70, 0.34], [0.92, 0.44]];
        let h = 0.10;
        for (const peak of peaks) {
            const d = (x / cols - peak[0]) / 0.17;
            h = Math.max(h, peak[1] * Math.exp(-d * d));
        }
        return Math.max(0, Math.round(horizon - h * horizon));
    }

    // A four-step sky with checkerboard dithering between the steps.
    function paintSky(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const tones = [root.pal.sky0, root.pal.sky1, root.pal.sky2, root.pal.sky3];
        // The top half stays at the darkest tone: the title and the big
        // temperature sit there and need a calm background to read on.
        for (let y = 0; y < horizon; y++) {
            const raw = horizon <= 1 ? 0 : y / (horizon - 1);
            const t = Math.max(0, (raw - 0.52) / 0.48);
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

    function paintStars(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.glow;
        const count = Math.round(cols * 0.22);
        for (let i = 0; i < count; i++) {
            const x = Math.floor(root.prand(i * 3.1) * cols);
            const y = Math.floor(root.prand(i * 7.7 + 1.3) * horizon * 0.68);
            ctx.fillRect(x * s, y * s, s, s);
            if (root.prand(i * 5.5) > 0.86) {
                ctx.fillRect((x + 1) * s, y * s, s, s);
                ctx.fillRect((x - 1) * s, y * s, s, s);
                ctx.fillRect(x * s, (y + 1) * s, s, s);
                ctx.fillRect(x * s, (y - 1) * s, s, s);
            }
        }
    }

    // Sun or moon: the same wet-pixel disc, with a dithered halo by day and
    // craters by night.
    function paintBody(ctx, cols: int, horizon: int): int {
        const s = root.cell;
        const r = Math.max(5, Math.round(horizon * 0.17));
        const cx = Math.round(cols * (0.14 + 0.38 * root.progress));
        const cy = Math.round(horizon * 0.80 - Math.sin(Math.PI * root.progress) * horizon * 0.42);
        if (!root.night) {
            ctx.fillStyle = root.pal.glow;
            for (let y = -r - 4; y <= r + 4; y++) {
                for (let x = -r - 4; x <= r + 4; x++) {
                    const d = Math.sqrt(x * x + y * y);
                    if (d > r + 0.6 && d <= r + 4 && ((x + y) & 1) === 0)
                        ctx.fillRect((cx + x) * s, (cy + y) * s, s, s);
                }
            }
        }
        ctx.fillStyle = root.pal.body;
        for (let y = -r; y <= r; y++) {
            const w = Math.floor(Math.sqrt(Math.max(0, r * r - y * y)));
            ctx.fillRect(Math.round((cx - w) * s), Math.round((cy + y) * s), (w * 2 + 1) * s, s);
        }
        if (root.night) {
            ctx.fillStyle = root.pal.bodyDim;
            const spots = [[-0.34, -0.20, 0.20], [0.28, 0.12, 0.26], [-0.04, 0.44, 0.16],
                [0.44, -0.36, 0.12]];
            for (const spot of spots) {
                const rr = Math.max(1, Math.round(r * spot[2]));
                const px = Math.round(cx + spot[0] * r);
                const py = Math.round(cy + spot[1] * r);
                ctx.fillRect((px - rr) * s, (py - rr) * s, (rr * 2 + 1) * s, s);
                ctx.fillRect((px - rr) * s, (py + rr) * s, (rr * 2 + 1) * s, s);
            }
        }
        return cx;
    }

    function paintClouds(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const many = root.kind !== "clear";
        ctx.fillStyle = root.pal.cloud;
        const count = many ? 4 : 2;
        for (let c = 0; c < count; c++) {
            const cx = Math.round(cols * (0.10 + c * 0.23 + root.prand(c * 2.7) * 0.08));
            const cy = Math.round(horizon * (0.50 + root.prand(c + 9) * 0.14));
            const w = Math.round(cols * (many ? 0.14 : 0.10));
            const h = Math.max(2, Math.round(horizon * 0.06));
            for (let y = -h; y <= h; y++) {
                for (let x = -w; x <= w; x++) {
                    const d = (x * x) / (w * w) + (y * y) / (h * h);
                    if (d > 1)
                        continue;
                    // Solid belly, dithered rim: reads as a cloud, not noise.
                    if (d > 0.55 && ((x + y) & 1) === 0)
                        continue;
                    ctx.fillRect((cx + x) * s, (cy + y) * s, s, s);
                }
            }
        }
    }

    function paintBirds(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < 3; i++) {
            const x = Math.round(cols * (0.30 + i * 0.14));
            const y = Math.round(horizon * (0.20 + (i % 2) * 0.09));
            ctx.fillRect((x - 2) * s, (y - 1) * s, s, s);
            ctx.fillRect((x + 2) * s, (y - 1) * s, s, s);
            ctx.fillRect((x - 1) * s, y * s, s, s);
            ctx.fillRect((x + 1) * s, y * s, s, s);
            ctx.fillRect(x * s, (y + 1) * s, s, s);
        }
    }

    // Far ridge: sharp peaks, dithered shoulder.
    function paintRidge(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ridge;
        for (let x = 0; x < cols; x++) {
            const top = root.ridgeTop(x, cols, horizon);
            ctx.fillRect(x * s, top * s, s, (horizon - top) * s);
        }
        ctx.fillStyle = root.pal.ridgeLit;
        for (let x = 0; x < cols; x++) {
            const top = root.ridgeTop(x, cols, horizon);
            if (((x + top) & 1) === 0)
                ctx.fillRect(x * s, (top + 3) * s, s, s);
        }
    }

    // Near hills: low rolling shapes that sit in front of the peaks and give
    // the horizon some depth instead of one flat cut.
    function paintHills(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const tops = [];
        for (let x = 0; x < cols; x++) {
            const t = x / cols;
            const h = 0.045 + 0.030 * Math.sin(t * 6.3 + 0.7)
                + 0.018 * Math.sin(t * 15.1 + 2.1) + 0.010 * Math.sin(t * 31.7);
            tops.push(Math.round(horizon - h * horizon * 1.7));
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

    function paintWater(ctx, cols: int, rows: int, horizon: int, bodyX: int): void {
        const s = root.cell;
        const depth = rows - horizon;
        ctx.fillStyle = root.pal.water;
        ctx.fillRect(0, horizon * s, cols * s, depth * s);

        // The sun or moon smears down the lake as dashes that thin out.
        if (root.kind !== "fog") {
            ctx.fillStyle = root.pal.glow;
            const span = Math.max(2, Math.round(depth * 0.45));
            for (let i = 0; i < span; i++) {
                if (i % 2 === 1)
                    continue;
                const t = i / span;
                const w = Math.max(1, Math.round(cols * 0.045 * (1 - t)));
                ctx.fillRect(Math.round((bodyX - w) * s), (horizon + 1 + i) * s,
                    (w * 2 + 1) * s, s);
            }
        }

        ctx.fillStyle = root.pal.waterLit;
        const streaks = Math.round(depth * 1.4);
        for (let i = 0; i < streaks; i++) {
            const y = horizon + 1 + Math.floor(root.prand(i * 2.3) * Math.max(1, depth - 1));
            const x = Math.floor(root.prand(i * 5.1 + 3) * cols);
            const len = 2 + Math.floor(root.prand(i * 7.9) * 5);
            ctx.fillRect(x * s, y * s, len * s, s);
        }
    }

    // Rain rings: squashed pixel ellipses that read as drops hitting the lake.
    function paintRipples(ctx, cols: int, rows: int, horizon: int): void {
        const s = root.cell;
        const depth = rows - horizon;
        if (depth < 8)
            return;
        ctx.fillStyle = root.pal.waterLit;
        for (let i = 0; i < 6; i++) {
            const cx = Math.round(cols * (0.08 + root.prand(i * 9.3) * 0.84));
            const cy = horizon + 3 + Math.round(root.prand(i * 4.1) * (depth - 6));
            const r = 2 + Math.floor(root.prand(i * 2.7) * 3);
            for (let a = 0; a < 26; a++) {
                const ang = (a / 26) * Math.PI * 2;
                const x = Math.round(cx + Math.cos(ang) * r * 1.9);
                const y = Math.round(cy + Math.sin(ang) * r * 0.75);
                ctx.fillRect(x * s, y * s, s, s);
            }
        }
    }

    function fir(ctx, cx: int, baseY: int, h: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < h; i++) {
            const y = baseY - h + i;
            const half = Math.floor(i * 0.34) + (i % 3 === 0 ? 0 : 1);
            ctx.fillRect((cx - half) * s, y * s, (half * 2 + 1) * s, s);
        }
        ctx.fillRect(cx * s, baseY * s, s, Math.max(2, Math.round(h * 0.16)) * s);
    }

    // The bank, the cabin and the firs, then the cabin's dark smear on the
    // water underneath it.
    function paintShore(ctx, cols: int, rows: int, horizon: int): void {
        const s = root.cell;
        const bankX = Math.round(cols * 0.30);
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect(bankX * s, horizon * s, Math.round(cols * 0.7) * s, s * 2);
        for (let x = bankX - 12; x < bankX; x++) {
            if (((x + horizon) & 1) === 0)
                ctx.fillRect(x * s, horizon * s, s, s);
        }

        const hw = Math.max(12, Math.round(cols * 0.10));
        const hh = Math.max(7, Math.round(cols * 0.075));
        const hx = Math.round(cols * 0.60);
        const by = horizon + 1;
        const roofH = Math.max(3, Math.round(hh * 0.8));

        // Walls in a mid tone, roof and trim in ink, so the cabin reads as a
        // house and not another dark blob on the bank.
        ctx.fillStyle = root.pal.wall;
        ctx.fillRect(hx * s, (by - hh) * s, hw * s, hh * s);
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < roofH; i++) {
            const half = Math.round((i + 1) * (hw / 2 + 2) / roofH);
            ctx.fillRect((hx + Math.round(hw / 2) - half) * s, (by - hh - roofH + i) * s,
                (half * 2 + 1) * s, s);
        }
        ctx.fillRect(hx * s, (by - hh) * s, s, hh * s);
        ctx.fillRect((hx + hw - 1) * s, (by - hh) * s, s, hh * s);

        // Warm windows: the only bright thing on the bank.
        ctx.fillStyle = root.pal.warm;
        const wy = by - hh + Math.max(2, Math.round(hh * 0.30));
        ctx.fillRect((hx + 2) * s, wy * s, 3 * s, 3 * s);
        ctx.fillRect((hx + hw - 5) * s, wy * s, 3 * s, 3 * s);
        if (hw > 16)
            ctx.fillRect((hx + Math.round(hw / 2) - 1) * s, (wy + 4) * s, 2 * s, 2 * s);

        // Reflection: the same footprint, broken up as it goes down.
        const depth = rows - horizon;
        const smear = Math.max(3, Math.round(depth * 0.34));
        ctx.fillStyle = root.pal.wall;
        for (let i = 0; i < smear; i++) {
            const y = by + 1 + i;
            const thin = 1 - i / smear;
            for (let x = 0; x < hw; x++) {
                const edge = root.prand(i * 3.3) * hw * thin * 0.5;
                if (x < edge || x > hw - edge)
                    continue;
                if (((x + y) & 1) === 0)
                    ctx.fillRect((hx + x) * s, y * s, s, s);
            }
        }
        ctx.fillStyle = root.pal.warm;
        for (let i = 0; i < Math.min(6, smear); i += 2)
            ctx.fillRect((hx + 3) * s, (by + 2 + i) * s, 3 * s, s);

        const treeH = Math.max(10, Math.round(cols * 0.085));
        root.fir(ctx, Math.round(cols * 0.48), horizon, treeH);
        root.fir(ctx, Math.round(cols * 0.52), horizon + 1, Math.round(treeH * 0.75));
        root.fir(ctx, Math.round(cols * 0.78), horizon + 1, Math.round(treeH * 1.1));
        root.fir(ctx, Math.round(cols * 0.85), horizon, Math.round(treeH * 0.8));
    }

    function paintRain(ctx, cols: int, rows: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.dust;
        const count = Math.round(cols * 1.0);
        for (let i = 0; i < count; i++) {
            const x = Math.floor(root.prand(i * 1.7) * cols);
            const y = Math.floor(root.prand(i * 4.3 + 2) * rows * 0.92);
            const len = 2 + Math.floor(root.prand(i * 8.1) * 3);
            for (let k = 0; k < len; k++)
                ctx.fillRect((x + k) * s, (y + k) * s, s, s);
        }
    }

    function paintSnow(ctx, cols: int, rows: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.glow;
        const count = Math.round(cols * 0.9);
        for (let i = 0; i < count; i++) {
            const x = Math.floor(root.prand(i * 2.9) * cols);
            const y = Math.floor(root.prand(i * 6.1 + 4) * rows * 0.9);
            ctx.fillRect(x * s, y * s, s, s);
            if (root.prand(i * 11.3) > 0.72) {
                ctx.fillRect((x + 1) * s, y * s, s, s);
                ctx.fillRect(x * s, (y + 1) * s, s, s);
                ctx.fillRect((x + 1) * s, (y + 1) * s, s, s);
            }
        }
    }

    // Mist: wide dithered bands that eat the hills a row at a time.
    function paintFog(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.dust;
        for (let b = 0; b < 5; b++) {
            const y = Math.round(horizon * (0.48 + b * 0.11) + root.prand(b * 2.2) * horizon * 0.03);
            const thick = 1 + (b % 2);
            for (let x = 0; x < cols; x++) {
                if (((x + b) & 1) === 0)
                    ctx.fillRect(x * s, y * s, s, thick * s);
            }
        }
    }

    // The bolt drops through the lower sky, clear of the title block: a pale
    // core with a two-pixel halo so it still reads through the rain.
    function paintBolt(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const bx = Math.round(cols * 0.27);
        const top = Math.round(horizon * 0.40);
        const steps = [[0, 0], [3, 5], [-3, 10], [2, 15], [5, 20], [-2, 25], [2, 30],
            [-3, 35], [0, 40], [3, 45], [4, 22], [-6, 28]];
        ctx.fillStyle = root.pal.glow;
        for (const step of steps)
            ctx.fillRect((bx + step[0] - 1) * s, (top + step[1] - 1) * s, 6 * s, 6 * s);
        ctx.fillStyle = root.pal.body;
        for (const step of steps)
            ctx.fillRect((bx + step[0]) * s, (top + step[1]) * s, 4 * s, 4 * s);
    }

    // Bottom of the scene dithers into the chart plate, so the picture hands
    // over to the time row instead of stopping at a hard seam. The band is
    // given as fractions of the scene height (0..1).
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

    // Foreground grass, painted last so it stays a crisp silhouette over the
    // fade: the picture keeps its front edge all the way down.
    function paintGrass(ctx, cols: int, rows: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < 38; i++) {
            const x = Math.round(root.prand(i * 5.3) * cols * 0.55);
            const h = Math.round(rows * (0.05 + root.prand(i * 2.9) * 0.15));
            const lean = root.prand(i * 7.7) > 0.7 ? 1 : 0;
            for (let k = 0; k < h; k++) {
                const y = rows - h + k;
                const dx = lean !== 0 && k > h * 0.72 ? 1 : 0;
                ctx.fillRect((x + dx) * s, y * s, s, s);
            }
            if (i % 4 === 0)
                ctx.fillRect(x * s, (rows - h) * s, 2 * s, 2 * s);
        }
        ctx.fillRect(0, (rows - 1) * s, cols * s, s);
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

            const horizon = Math.round(rows * 0.60);

            root.paintSky(ctx, cols, horizon);
            if (root.night && root.kind !== "fog")
                root.paintStars(ctx, cols, horizon);
            if (root.kind !== "clear")
                root.paintClouds(ctx, cols, horizon);
            if (root.kind !== "fog")
                root.paintBody(ctx, cols, horizon);
            if (root.kind === "clear" && !root.night)
                root.paintBirds(ctx, cols, horizon);
            if (root.kind !== "fog") {
                root.paintRidge(ctx, cols, horizon);
                root.paintHills(ctx, cols, horizon);
            }

            const bodyX = Math.round(cols * (0.14 + 0.38 * root.progress));
            root.paintWater(ctx, cols, rows, horizon, bodyX);
            if (root.kind === "rain" || root.kind === "storm")
                root.paintRipples(ctx, cols, rows, horizon);
            root.paintShore(ctx, cols, rows, horizon);

            if (root.kind === "fog") {
                root.paintFog(ctx, cols, horizon);
                root.paintFog(ctx, cols, Math.round(horizon * 1.35));
            }
            if (root.kind === "rain")
                root.paintRain(ctx, cols, rows);
            if (root.kind === "storm") {
                root.paintBolt(ctx, cols, horizon);
                root.paintRain(ctx, cols, rows);
            }
            if (root.kind === "snow")
                root.paintSnow(ctx, cols, rows);

            // Picture sinks into the plate, the grass stays on top of that,
            // then its roots dissolve too so nothing ends on a hard edge.
            root.paintFade(ctx, cols, rows, 0.40, 0.98);
            root.paintGrass(ctx, cols, rows);
            root.paintFade(ctx, cols, rows, 0.90, 1.0);
        }
    }
}
