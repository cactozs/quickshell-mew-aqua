import QtQuick
import "../../theme"

// Pixel-art weather postcard. Two cached layers (sky behind, land and lake in
// front) and one live layer on top that animates while animations are on:
// clouds drift, the sun or moon slides along its arc, mist rolls, rain falls,
// snow settles, ripples spread across the lake. Everything is painted on the
// Theme.unit grid, so it stays crisp and follows the wallpaper palette.
Item {
    id: root

    // clear | cloud | rain | snow | fog | storm
    property string kind: "fog"
    property bool night: false
    // 0..1 of the way across the sky: sun through the day, moon through the night.
    property real progress: 0.5
    property int cell: Theme.unit
    // The chart plate colour: the scene dithers into it at the bottom edge.
    property color fadeColor: Theme.widgetPlate
    property bool animate: Theme.motion
    // Frame counter for the live layer. Everything moving is a function of it.
    property int tick: 0

    // What is actually painted: swapped at the peak of the dark veil so a
    // change of condition never flashes straight from one sky to the next.
    property string sceneKind: root.kind
    // Real precipitation strength 0..1 (weather code + mm/h).
    property real targetStrength: 1
    property real strength: 1
    // 0..1 dark veil over the scene that covers the swap.
    property real veil: 0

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
                ridge: Theme.blend(deep, plate, 0.40),
                ridgeLit: Theme.blend(plate, acc, 0.30),
                hill: Theme.blend(deep, plate, 0.62),
                hillLit: Theme.blend(plate, acc, 0.22),
                water: Theme.blend(deep, acc, 0.16),
                waterLit: Theme.blend(acc, light, 0.20),
                cloud: Theme.blend(plate, acc, 0.18),
                cloudLow: Theme.blend(deep, acc, 0.30),
                dust: Theme.blend(light, acc, 0.30),
                body: light,
                bodyDim: Theme.blend(light, acc, 0.40),
                glow: Theme.blend(light, acc, 0.60),
                wall: Theme.blend(plate, acc, 0.45),
                snow: Theme.blend(acc, light, 0.30),
                ink: String(Theme.paintInk),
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
            // On paper the deck stays pale, so the dark title and the big
            // temperature keep their contrast over it.
            cloud: Theme.light
                ? Theme.blend(String(Theme.plate), String(Theme.text), 0.22)
                : Theme.blend(light, plate, 0.30),
            cloudLow: Theme.light
                ? Theme.blend(String(Theme.plate), String(Theme.text), 0.40)
                : Theme.blend(acc, plate, 0.25),
            dust: Theme.blend(light, acc, 0.40),
            body: Theme.light ? Theme.blend(String(Theme.plate), "white", 0.6) : Theme.blend(light, "white", 0.25),
            bodyDim: Theme.blend(acc, plate, 0.35),
            glow: Theme.blend(light, "white", 0.10),
            wall: Theme.blend(light, plate, 0.30),
            snow: Theme.blend(light, "white", 0.45),
            ink: String(Theme.paintInk),
            warm: String(Theme.signal)
        };
    }

    // Ordered 4x4 dither: turns a plain rectangle into a graded fade.
    readonly property var bayer: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

    onKindChanged: root.beginTransition()
    onTargetStrengthChanged: root.beginStrength()
    onStrengthChanged: if (!root.animate) canvas.requestPaint()
    onSceneKindChanged: root.repaint()
    onNightChanged: root.repaint()
    onProgressChanged: root.repaint()
    onCellChanged: root.repaint()
    onFadeColorChanged: root.repaint()
    onWidthChanged: root.repaint()
    onHeightChanged: root.repaint()
    onAnimateChanged: {
        root.tick = 0;
        canvas.requestPaint();
    }

    // The clock pushing the sun across the sky moves gradually, not in hops.
    Behavior on progress {
        enabled: Theme.motion
        NumberAnimation { duration: Theme.animSlow + 360; easing.type: Easing.OutCubic }
    }

    function repaint(): void {
        backCache.requestPaint();
        frontCache.requestPaint();
        canvas.requestPaint();
    }

    // Change of condition: the sky darkens first, then the new scene takes
    // over under the veil and its weather builds up from a whisper to the
    // strength the forecast actually reports.
    function beginTransition(): void {
        if (!Theme.motion) {
            transitionAnim.stop();
            strengthAnim.stop();
            root.sceneKind = root.kind;
            root.veil = 0;
            root.strength = root.targetStrength;
            root.repaint();
            return;
        }
        transitionAnim.restart();
    }

    function beginStrength(): void {
        if (!Theme.motion) {
            root.strength = root.targetStrength;
            root.repaint();
            return;
        }
        if (transitionAnim.running)
            return;
        strengthAnim.restart();
    }

    SequentialAnimation {
        id: transitionAnim

        NumberAnimation {
            target: root
            property: "veil"
            to: 0.42
            duration: 240
            easing.type: Easing.InOutQuad
        }

        ScriptAction {
            script: {
                root.sceneKind = root.kind;
                root.strength = Math.min(root.strength, 0.08);
                root.repaint();
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "veil"
                to: 0
                duration: 700
                easing.type: Easing.InOutQuad
            }

            NumberAnimation {
                target: root
                property: "strength"
                to: root.targetStrength
                duration: 900
                easing.type: Easing.OutCubic
            }
        }
    }

    NumberAnimation {
        id: strengthAnim
        target: root
        property: "strength"
        to: root.targetStrength
        duration: 600
        easing.type: Easing.OutCubic
    }

    // Deterministic noise: the scene must look the same on every repaint.
    function prand(i: real): real {
        const v = Math.sin(i * 12.9898 + 4.1414) * 43758.5453;
        return v - Math.floor(v);
    }

    function gridCols(): int {
        return Math.ceil(width / root.cell);
    }

    function gridRows(): int {
        return Math.ceil(height / root.cell);
    }

    function horizonOf(rows: int): int {
        return Math.round(rows * 0.60);
    }

    function bodyCentre(cols: int, horizon: int): var {
        const r = Math.max(5, Math.round(horizon * 0.17));
        const wobble = root.animate ? Math.sin(root.tick * 0.055) * 0.030 : 0;
        const p = Math.max(0, Math.min(1, root.progress + wobble));
        const bob = root.animate ? Math.round(Math.sin(root.tick * 0.09) * 1.2) : 0;
        const cx = Math.round(cols * (0.14 + 0.38 * p));
        const cy = Math.round(horizon * 0.80 - Math.sin(Math.PI * p) * horizon * 0.42) + bob;
        return { x: cx, y: cy, r: r };
    }

    // ---- sky ------------------------------------------------------------------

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

    // ---- animate: stars --------------------------------------------------------

    function paintStars(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.glow;
        const count = Math.round(cols * 0.22);
        const blink = root.animate ? Math.floor(root.tick / 8) : 0;
        for (let i = 0; i < count; i++) {
            const x = Math.floor(root.prand(i * 3.1) * cols);
            const y = Math.floor(root.prand(i * 7.7 + 1.3) * horizon * 0.68);
            if (root.animate && root.prand(i * 21.3 + blink * 1.7) > 0.82)
                continue;
            ctx.fillRect(x * s, y * s, s, s);
            if (root.prand(i * 5.5) > 0.86) {
                ctx.fillRect((x + 1) * s, y * s, s, s);
                ctx.fillRect((x - 1) * s, y * s, s, s);
                ctx.fillRect(x * s, (y + 1) * s, s, s);
                ctx.fillRect(x * s, (y - 1) * s, s, s);
            }
        }
    }

    // ---- animate: sun or moon ---------------------------------------------------

    function paintBody(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const spot = root.bodyCentre(cols, horizon);
        const cx = spot.x;
        const cy = spot.y;
        const r = spot.r;

        if (!root.night) {
            // Halo as broken dashes, plus slow rays that turn with the clock.
            ctx.fillStyle = root.pal.glow;
            for (let y = -r - 4; y <= r + 4; y++) {
                const outer = Math.floor(Math.sqrt(Math.max(0, (r + 4) * (r + 4) - y * y)));
                const inner = Math.floor(Math.sqrt(Math.max(0, (r + 0.6) * (r + 0.6) - y * y)));
                if (outer <= inner)
                    continue;
                const off = (y & 1) === 0 ? 0 : 1;
                for (let x = outer; x > inner; x -= 2)
                    if (((x + y) & 1) === 0 || off === 0)
                        ctx.fillRect((cx + x) * s, (cy + y) * s, s, s);
                for (let x = -outer; x < -inner; x += 2)
                    if (((x + y) & 1) === 0 || off === 0)
                        ctx.fillRect((cx + x) * s, (cy + y) * s, s, s);
            }
            if (root.sceneKind === "clear") {
                const spin = root.animate ? root.tick * 0.006 : 0;
                for (let i = 0; i < 14; i++) {
                    const angle = (i / 14) * Math.PI * 2 + spin;
                    const len = 3 + ((i % 3) === 0 ? 2 : 0);
                    for (let k = 0; k < len; k++) {
                        const rad = r + 6 + k * 2;
                        const x = Math.round(cx + Math.cos(angle) * rad);
                        const y = Math.round(cy + Math.sin(angle) * rad);
                        if (y > horizon - 2)
                            continue;
                        ctx.fillRect(x * s, y * s, s, s);
                    }
                }
            }
        }

        if (Theme.light) {
            ctx.fillStyle = root.pal.ink;
            for (let y = -r - 1; y <= r + 1; y++) {
                const w = Math.floor(Math.sqrt(Math.max(0, (r + 1) * (r + 1) - y * y)));
                ctx.fillRect(Math.round((cx - w) * s), Math.round((cy + y) * s), s, s);
                if (w > 0)
                    ctx.fillRect(Math.round((cx + w - 1) * s), Math.round((cy + y) * s), s, s);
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
    }

    // ---- animate: clouds --------------------------------------------------------

    // One cloud row: solid belly, two dithered pixels on each side.
    function cloudRow(ctx, cx: int, y: int, half: int): void {
        const s = root.cell;
        if (half <= 0)
            return;
        const core = Math.max(0, half - 2);
        if (core > 0)
            ctx.fillRect((cx - core) * s, y * s, core * 2 * s, s);
        for (let k = 0; k < 2; k++) {
            if (((cx + k + y) & 1) === 0) {
                ctx.fillRect((cx + core + k) * s, y * s, s, s);
                ctx.fillRect((cx - core - 1 - k) * s, y * s, s, s);
            }
        }
    }

    // Clouds drift slowly to the right; the deck is thicker under rain and
    // overcast, and the sun only shows through when the sky is clear.
    function paintClouds(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const heavy = root.sceneKind === "storm" || root.sceneKind === "rain" || root.sceneKind === "snow";
        const deck = root.sceneKind === "cloud";
        const count = root.sceneKind === "clear" ? 2 : (deck ? 6 : (heavy ? 5 : 4));
        for (let c = 0; c < count; c++) {
            const w = Math.round(cols * (deck ? 0.20 : (heavy ? 0.13 : 0.11))
                * (0.8 + root.prand(c * 3.3) * 0.5));
            const h = Math.max(2, Math.round(horizon * (deck ? 0.075 : 0.06)));
            const drift = root.animate ? root.tick * 0.22 : 0;
            const span = cols + w * 3;
            const raw = (root.prand(c * 2.7) * span + drift + c * cols * 0.19) % span;
            const cx = Math.round(raw - w);
            const cy = Math.round(horizon * (0.46 + root.prand(c + 9) * 0.20));
            for (let y = -h; y <= h; y++) {
                const half = Math.round(w * Math.sqrt(Math.max(0, 1 - (y * y) / (h * h))));
                if (y === h)
                    continue;
                // Loaded skies get a dark underside, so the deck reads as
                // heavy cloud instead of dissolving into the sky.
                ctx.fillStyle = heavy && y > 0 ? root.pal.cloudLow : root.pal.cloud;
                root.cloudRow(ctx, cx, cy + y, half);
            }
        }
    }

    // ---- animate: bucket and ground ---------------------------------------------

    function paintBirds(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < 3; i++) {
            const glide = root.animate ? Math.round(root.tick * 0.12) % (cols + 40) : 0;
            const x = Math.round(cols * (0.30 + i * 0.14)) + glide;
            const bob = root.animate ? Math.round(Math.sin(root.tick * 0.1 + i) * 1.2) : 0;
            const y = Math.round(horizon * (0.20 + (i % 2) * 0.09)) + bob;
            if (x > cols + 4)
                continue;
            ctx.fillRect((x - 2) * s, (y - 1) * s, s, s);
            ctx.fillRect((x + 2) * s, (y - 1) * s, s, s);
            ctx.fillRect((x - 1) * s, y * s, s, s);
            ctx.fillRect((x + 1) * s, y * s, s, s);
            ctx.fillRect(x * s, (y + 1) * s, s, s);
        }
    }

    // ---- animate: mist ------------------------------------------------------------

    // Wide dashed bands rolling across the valley; they hide more of the hills
    // the further down the mist sits.
    function paintFog(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.dust;
        for (let b = 0; b < 7; b++) {
            const y = Math.round(horizon * (0.46 + b * 0.10)
                + root.prand(b * 2.2) * horizon * 0.03);
            const thick = 1 + (b % 2);
            const dir = (b % 2) === 0 ? 1 : -1;
            const shift = root.animate ? Math.round(root.tick * (0.12 + (b % 3) * 0.05) * dir) : 0;
            const dash = 4 + (b % 3);
            const gap = 6 + (b % 4) * 2;
            ctx.fillStyle = b % 2 === 0 ? root.pal.dust : root.pal.glow;
            for (let x = -dash * 2; x < cols + dash * 2; x += dash + gap) {
                const sx = ((x + shift) % (cols + dash * 2) + cols + dash * 2) % (cols + dash * 2) - dash * 2;
                ctx.fillRect(sx * s, y * s, dash * s, thick * s);
            }
        }
    }

    // ---- land: ridge, hills, lake, cabin ------------------------------------------

    function ridgeTop(x: int, cols: int, horizon: int): int {
        const peaks = [[0.16, 0.46], [0.40, 0.62], [0.70, 0.34], [0.92, 0.44]];
        let h = 0.10;
        for (const peak of peaks) {
            const d = (x / cols - peak[0]) / 0.17;
            h = Math.max(h, peak[1] * Math.exp(-d * d));
        }
        return Math.max(0, Math.round(horizon - h * horizon));
    }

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
        if (root.sceneKind !== "fog" && root.sceneKind !== "cloud") {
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

        // Still water rows: short dashes, denser toward the horizon.
        ctx.fillStyle = root.pal.waterLit;
        const rowsOfDashes = Math.max(2, Math.round(depth * 0.5));
        for (let r = 0; r < rowsOfDashes; r++) {
            const y = horizon + 1 + r * 2;
            if (y >= rows)
                break;
            const spread = 6 + r;
            const count = Math.max(2, Math.round(cols / (spread * 2)));
            for (let i = 0; i < count; i++) {
                const x = Math.floor(root.prand(r * 5.7 + i * 3.1) * cols);
                const len = 1 + Math.floor(root.prand(r * 2.3 + i) * 2);
                ctx.fillRect(x * s, y * s, len * s, s);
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
        if (root.sceneKind === "snow") {
            ctx.fillStyle = root.pal.snow;
            for (let i = 0; i < h; i += 3) {
                const half = Math.max(1, Math.floor(i * 0.34));
                ctx.fillRect((cx - half) * s, (baseY - h + i) * s, (half * 2 + 1) * s, s);
            }
        }
    }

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

        // Snow settles on the bank and the roof line.
        if (root.sceneKind === "snow") {
            ctx.fillStyle = root.pal.snow;
            ctx.fillRect(bankX * s, horizon * s, Math.round(cols * 0.7) * s, s);
            for (let i = 0; i < roofH; i += 2) {
                const half = Math.round((i + 1) * (hw / 2 + 2) / roofH);
                ctx.fillRect((hx + Math.round(hw / 2) - half) * s, (by - hh - roofH + i) * s,
                    (half * 2 + 1) * s, s);
            }
        }
    }

    // Bottom of the scene dithers into the chart plate, so the picture hands
    // over to the time row instead of stopping at a hard seam.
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

    // ---- animate: precipitation ---------------------------------------------------

    // Rain streaks fall a cell or two per frame and wrap around the bottom.
    // Density, speed and streak length follow the real intensity: a drizzle
    // gets a few slow drops, a downpour a dense fast sheet.
    function paintRain(ctx, cols: int, rows: int, heavy: bool): void {
        const s = root.cell;
        const st = Math.max(0, Math.min(1, root.strength));
        if (st <= 0.02)
            return;
        ctx.fillStyle = root.pal.dust;
        const density = heavy ? 0.95 : 0.62;
        const count = Math.round(cols * density * (0.18 + 0.82 * st));
        const span = Math.ceil(rows * 0.95);
        for (let i = 0; i < count; i++) {
            const x = Math.floor(root.prand(i * 1.7) * cols);
            const base = Math.floor(root.prand(i * 4.3 + 2) * span);
            const speed = 1 + Math.floor(root.prand(i * 9.7) * (1 + Math.round(st)));
            const y = root.animate ? (base + root.tick * speed) % span : base;
            const len = 1 + (st > 0.25 ? 1 : 0)
                + (root.prand(i * 8.1) > 0.65 && st > 0.55 ? 1 : 0);
            for (let k = 0; k < len; k++)
                ctx.fillRect((x + k) * s, (y + k) * s, s, s);
        }
    }

    function paintSnow(ctx, cols: int, rows: int): void {
        const s = root.cell;
        const st = Math.max(0, Math.min(1, root.strength));
        if (st <= 0.02)
            return;
        ctx.fillStyle = root.pal.glow;
        const count = Math.round(cols * 0.9 * (0.15 + 0.85 * st));
        const span = Math.ceil(rows * 0.9);
        for (let i = 0; i < count; i++) {
            const baseY = Math.floor(root.prand(i * 6.1 + 4) * span);
            const sway = root.animate
                ? Math.round(Math.sin(root.tick * 0.12 + i * 1.7) * 1.6) : 0;
            const x = Math.floor(root.prand(i *2.9) * cols) + sway;
            const y = root.animate ? (baseY + Math.floor(root.tick * 0.35 + root.prand(i) * 3)) % span : baseY;
            ctx.fillRect(x * s, y * s, s, s);
            if (root.prand(i * 11.3) > 0.72) {
                ctx.fillRect((x + 1) * s, y * s, s, s);
                ctx.fillRect(x * s, (y + 1) * s, s, s);
                ctx.fillRect((x + 1) * s, (y + 1) * s, s, s);
            }
        }
    }

    // Rain rings: squashed ellipses that grow and fade out on the lake.
    function paintRipples(ctx, cols: int, rows: int, horizon: int): void {
        const s = root.cell;
        const depth = rows - horizon;
        if (depth < 8)
            return;
        const rings = Math.round(5 * Math.max(0, Math.min(1, root.strength)));
        if (rings <= 0)
            return;
        ctx.fillStyle = root.pal.waterLit;
        for (let i = 0; i < rings; i++) {
            const cx = Math.round(cols * (0.08 + root.prand(i * 9.3) * 0.84));
            const cy = horizon + 3 + Math.round(root.prand(i * 4.1) * (depth - 6));
            const grow = root.animate
                ? (root.prand(i * 3.9) * 6 + root.tick * 0.09) % 6
                : 2 + root.prand(i * 2.7) * 3;
            const r = Math.max(1, grow);
            const dense = grow < 4;
            for (let a = 0; a < 22; a++) {
                if (!dense && (a & 1) === 1)
                    continue;
                const ang = (a / 22) * Math.PI * 2;
                const x = Math.round(cx + Math.cos(ang) * r * 1.9);
                const y = Math.round(cy + Math.sin(ang) * r * 0.75);
                ctx.fillRect(x * s, y * s, s, s);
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
        // The halo breathes, the core stays lit: a bolt that blinks out reads
        // as a glitch rather than as lightning.
        const swell = root.animate ? (root.tick % 14 < 4 ? 2 : 1) : 1;
        ctx.fillStyle = root.pal.glow;
        for (const step of steps)
            ctx.fillRect((bx + step[0] - swell) * s, (top + step[1] - swell) * s,
                (4 + swell * 2) * s, (4 + swell * 2) * s);
        ctx.fillStyle = root.pal.body;
        for (const step of steps)
            ctx.fillRect((bx + step[0]) * s, (top + step[1]) * s, 4 * s, 4 * s);
    }

    // ---- layers -------------------------------------------------------------------

    // Static sky, painted once per condition or palette change.
    Canvas {
        id: backCache

        anchors.fill: parent
        antialiasing: false
        renderTarget: Canvas.Image

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cols = root.gridCols();
            const rows = root.gridRows();
            if (cols < 8 || rows < 8)
                return;
            root.paintSky(ctx, cols, root.horizonOf(rows));
        }
    }

    // Static land, lake, cabin and the dissolve into the chart plate.
    Canvas {
        id: frontCache

        anchors.fill: parent
        antialiasing: false
        renderTarget: Canvas.Image

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cols = root.gridCols();
            const rows = root.gridRows();
            if (cols < 8 || rows < 8)
                return;
            const horizon = root.horizonOf(rows);
            if (root.sceneKind !== "fog") {
                root.paintRidge(ctx, cols, horizon);
                root.paintHills(ctx, cols, horizon);
            }
            const spot = root.bodyCentre(cols, horizon);
            root.paintWater(ctx, cols, rows, horizon, spot.x);
            root.paintShore(ctx, cols, rows, horizon);
            root.paintFade(ctx, cols, rows, 0.40, 0.98);
            root.paintGrass(ctx, cols, rows);
            root.paintFade(ctx, cols, rows, 0.90, 1.0);
        }
    }

    // Everything that moves, composited over the two cached layers.
    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: false
        renderTarget: Canvas.Image

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const cols = root.gridCols();
            const rows = root.gridRows();
            if (cols < 8 || rows < 8)
                return;
            const horizon = root.horizonOf(rows);

            ctx.drawImage(backCache, 0, 0, width, height);

            if (root.night && !Theme.light && root.sceneKind !== "fog")
                root.paintStars(ctx, cols, horizon);
            // Cloud is overcast: the deck stays shut, nothing else shows through.
            if (root.sceneKind !== "clear")
                root.paintClouds(ctx, cols, horizon);
            if (root.sceneKind === "clear" || root.sceneKind === "rain" || root.sceneKind === "snow")
                root.paintBody(ctx, cols, horizon);
            if (root.sceneKind === "clear" && !root.night)
                root.paintBirds(ctx, cols, horizon);

            ctx.drawImage(frontCache, 0, 0, width, height);

            if (root.sceneKind === "fog")
                root.paintFog(ctx, cols, horizon);
            if (root.sceneKind === "rain" || root.sceneKind === "storm")
                root.paintRipples(ctx, cols, rows, horizon);
            if (root.sceneKind === "rain")
                root.paintRain(ctx, cols, rows, false);
            if (root.sceneKind === "storm") {
                root.paintBolt(ctx, cols, horizon);
                root.paintRain(ctx, cols, rows, true);
            }
            if (root.sceneKind === "snow")
                root.paintSnow(ctx, cols, rows);
        }
    }

    // Dark veil over the whole scene: covers the swap and calms the sky down.
    Rectangle {
        anchors.fill: parent
        color: root.pal.ink
        opacity: root.veil
        visible: root.veil > 0.001
    }

    // ~7 fps is enough for a pixel postcard and cheap on the CPU.
    Timer {
        interval: 145
        repeat: true
        running: root.animate
        onTriggered: {
            root.tick += 1;
            canvas.requestPaint();
        }
    }
}
