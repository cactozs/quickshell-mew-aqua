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
                far: Theme.blend(deep, Theme.blend(plate, acc, 0.30), 0.42),
                snowCap: Theme.blend(light, plate, 0.45),
                pine: Theme.blend(deep, acc, 0.22),
                roof: Theme.blend(deep, plate, 0.22),
                dock: Theme.blend(deep, plate, 0.36),
                houseA: Theme.blend(plate, acc, 0.34),
                houseB: Theme.blend(String(Theme.signal), plate, 0.45),
                houseC: Theme.blend(plate, light, 0.30),
                houseD: Theme.blend(acc, plate, 0.42),
                waterDeep: Theme.blend(deep, acc, 0.09),
                ink: String(Theme.paintInk),
                warm: String(Theme.signal)
            };
        }
        const paper = Theme.light;
        return {
            sky0: paper ? Theme.blend(acc, plate, 0.70) : Theme.blend(deep, acc, 0.42),
            sky1: paper ? Theme.blend(acc, plate, 0.45) : Theme.blend(deep, acc, 0.68),
            sky2: paper ? Theme.blend(acc, light, 0.25) : Theme.blend(acc, plate, 0.30),
            sky3: paper ? Theme.blend(light, plate, 0.35) : Theme.blend(acc, light, 0.30),
            ridge: paper ? Theme.blend(acc, deep, 0.40) : Theme.blend(acc, deep, 0.62),
            ridgeLit: paper ? Theme.blend(acc, plate, 0.25) : Theme.blend(acc, light, 0.20),
            hill: paper ? Theme.blend(acc, deep, 0.60) : Theme.blend(acc, deep, 0.78),
            hillLit: Theme.blend(acc, plate, 0.20),
            water: paper ? Theme.blend(acc, deep, 0.30) : Theme.blend(acc, deep, 0.58),
            waterLit: Theme.blend(light, acc, 0.25),
            // On paper the deck stays pale, so the dark title and the big
            // temperature keep their contrast over it.
            cloud: paper
                ? Theme.blend(String(Theme.plate), String(Theme.text), 0.22)
                : Theme.blend(light, plate, 0.30),
            cloudLow: paper
                ? Theme.blend(String(Theme.plate), String(Theme.text), 0.40)
                : Theme.blend(acc, plate, 0.50),
            dust: Theme.blend(light, acc, 0.40),
            body: paper ? light : Theme.blend(light, plate, 0.10),
            bodyDim: Theme.blend(acc, plate, 0.35),
            glow: Theme.blend(light, acc, 0.10),
            wall: Theme.blend(light, plate, 0.30),
            snow: paper ? Theme.blend(light, acc, 0.10) : Theme.blend(light, acc, 0.25),
            far: paper ? Theme.blend(acc, plate, 0.58) : Theme.blend(acc, deep, 0.28),
            snowCap: paper ? Theme.blend(String(Theme.plate), String(Theme.text), 0.12)
                : Theme.blend(light, acc, 0.15),
            pine: paper ? Theme.blend(acc, deep, 0.68) : Theme.blend(deep, acc, 0.35),
            roof: paper ? Theme.blend(acc, deep, 0.55) : Theme.blend(deep, acc, 0.22),
            dock: paper ? Theme.blend(acc, deep, 0.48) : Theme.blend(deep, acc, 0.18),
            houseA: paper ? Theme.blend(acc, plate, 0.38) : Theme.blend(acc, deep, 0.28),
            houseB: paper ? Theme.blend(String(Theme.signal), plate, 0.48)
                : Theme.blend(String(Theme.signal), deep, 0.30),
            houseC: paper ? Theme.blend(plate, light, 0.20) : Theme.blend(light, plate, 0.24),
            houseD: paper ? Theme.blend(acc, light, 0.38) : Theme.blend(acc, light, 0.22),
            waterDeep: paper ? Theme.blend(acc, deep, 0.42) : Theme.blend(deep, acc, 0.34),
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
        const cx = Math.round(cols * (0.34 + 0.42 * p));
        const cy = Math.round(horizon * 0.80 - Math.sin(Math.PI * p) * horizon * 0.42) + bob;
        return { x: cx, y: cy, r: r };
    }

    // ---- sky ------------------------------------------------------------------

    function paintSky(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const tones = [root.pal.sky0, root.pal.sky1, root.pal.sky2, root.pal.sky3];
        for (let y = 0; y < horizon; y++) {
            const raw = horizon <= 1 ? 0 : y / (horizon - 1);
            const f = Math.pow(raw, 1.3) * (tones.length - 1);
            const i0 = Math.max(0, Math.min(tones.length - 1, Math.floor(f)));
            const i1 = Math.max(0, Math.min(tones.length - 1, i0 + 1));
            const mix = f - i0;
            ctx.fillStyle = tones[i0];
            ctx.fillRect(0, y * s, cols * s, s);
            if (mix > 0.28) {
                const dense = mix > 0.70;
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
        const fog = root.sceneKind === "fog";
        const count = root.sceneKind === "clear" ? 2 : (deck ? 6 : (heavy ? 5 : (fog ? 4 : 3)));
        for (let c = 0; c < count; c++) {
            const w = Math.round(cols * (deck ? 0.26 : (heavy ? 0.20 : 0.15))
                * (0.8 + root.prand(c * 3.3) * 0.5));
            const h = Math.max(2, Math.round(horizon * (deck ? 0.075 : 0.045)));
            const drift = root.animate ? root.tick * 0.20 : 0;
            const span = cols + w * 3;
            const raw = (root.prand(c * 2.7) * span + drift + c * cols * 0.21) % span;
            const cx = Math.round(raw - w);
            const cy = Math.round(horizon * (0.14 + root.prand(c + 9) * 0.32));
            for (let y = -h; y <= h; y++) {
                const taper = 1 - Math.abs(y) / (h + 0.6);
                const half = Math.round(w * Math.sqrt(Math.max(0, taper)));
                if (y === h)
                    continue;
                ctx.fillStyle = heavy && y > 0 ? root.pal.cloudLow : root.pal.cloud;
                root.cloudRow(ctx, cx, cy + y, half);
            }
        }
        // Thin high streaks give an overcast sky its layered horizon look.
        if (deck || heavy || fog) {
            ctx.fillStyle = root.pal.cloudLow;
            for (let k = 0; k < 3; k++) {
                const y = Math.round(horizon * (0.06 + k * 0.055));
                const x = Math.round(((root.animate ? root.tick * 0.06 : 0)
                    + k * cols * 0.31) % cols);
                for (let i = 0; i < cols; i++) {
                    if (((i + k) & 7) < 6)
                        ctx.fillRect(((x + i) % cols) * s, y * s, s, s);
                }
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

    // ---- land: headlands, cliff, lighthouse, sea ----------------------------------

    // The far headland on the left: one long low shoulder running out to sea.
    function headlandTop(x: int, cols: int, horizon: int): int {
        const t = x / cols;
        const d = (t - 0.17) / 0.19;
        const h = 0.05 + 0.16 * Math.exp(-d * d);
        return Math.max(0, Math.round(horizon - h * horizon));
    }

    // The cliff on the right: a steep face out of the water and then a ledge.
    function cliffTop(x: int, cols: int, horizon: int): int {
        const t = x / cols;
        if (t < 0.52)
            return horizon;
        const rise = Math.min(1, (t - 0.52) / 0.09);
        const lift = 0.42 * rise * rise * (3 - 2 * rise);
        const roll = 0.015 * Math.sin(t * 11.0);
        return Math.max(0, Math.round(horizon - (lift + roll) * horizon));
    }

    function paintHeadlands(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const end = Math.round(cols * 0.52);
        ctx.fillStyle = root.pal.far;
        for (let x = 0; x < end; x++) {
            const top = root.headlandTop(x, cols, horizon);
            if (top < horizon)
                ctx.fillRect(x * s, top * s, s, (horizon - top) * s);
        }
        ctx.fillStyle = root.pal.snowCap;
        for (let x = 0; x < end; x++) {
            const top = root.headlandTop(x, cols, horizon);
            if (horizon - top > horizon * 0.15 && ((x + top) & 1) === 0)
                ctx.fillRect(x * s, top * s, s, s);
        }
    }

    function paintCliff(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const from = Math.round(cols * 0.52);
        ctx.fillStyle = root.pal.ridge;
        for (let x = from; x < cols; x++) {
            const top = root.cliffTop(x, cols, horizon);
            if (top < horizon)
                ctx.fillRect(x * s, top * s, s, (horizon - top) * s);
        }
        // Lit edge along the top of the rock, then strata down the face.
        ctx.fillStyle = root.pal.ridgeLit;
        for (let x = from; x < cols; x++) {
            const top = root.cliffTop(x, cols, horizon);
            if (top < horizon && ((x + top) & 1) === 0)
                ctx.fillRect(x * s, top * s, s, s);
        }
        for (let i = 0; i < 30; i++) {
            const x = Math.round(cols * (0.54 + root.prand(i * 3.3) * 0.44));
            const top = root.cliffTop(x, cols, horizon);
            const room = horizon - top;
            if (room < 8)
                continue;
            const y = top + 4 + Math.round(root.prand(i * 7.1) * (room - 6));
            ctx.fillRect(x * s, y * s, (2 + Math.floor(root.prand(i * 5.5) * 3)) * s, s);
        }
        if (root.sceneKind === "snow") {
            ctx.fillStyle = root.pal.snow;
            for (let x = from; x < cols; x++) {
                const top = root.cliffTop(x, cols, horizon);
                if (top < horizon)
                    ctx.fillRect(x * s, top * s, s, 2 * s);
            }
        }
    }

    // The tower on the ledge, with the lamp the beam and the night come from.
    function drawLighthouse(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const bx = Math.round(cols * 0.78);
        const base = root.cliffTop(bx, cols, horizon);
        const h = Math.max(16, Math.round(horizon * 0.30));
        const half = Math.max(2, Math.round(cols * 0.021));
        const stripe = Math.max(2, Math.round(h * 0.16));
        for (let i = 0; i < h; i++) {
            const taper = Math.max(1, Math.round(half * (1 - i / (h * 2.2))));
            const y = base - i;
            const painted = i > h * 0.42 && i < h * 0.42 + stripe;
            ctx.fillStyle = painted ? root.pal.houseB : root.pal.wall;
            ctx.fillRect((bx - taper) * s, y * s, (taper * 2 + 1) * s, s);
            ctx.fillStyle = root.pal.ink;
            ctx.fillRect((bx - taper - 1) * s, y * s, s, s);
            ctx.fillRect((bx + taper + 1) * s, y * s, s, s);
        }
        const top = base - h;
        const lampH = Math.max(3, Math.round(h * 0.12));
        const capH = Math.max(4, Math.round(h * 0.18));
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect((bx - half - 1) * s, top * s, (half * 2 + 3) * s, s);
        ctx.fillRect((bx - half) * s, (top - lampH) * s, s, lampH * s);
        ctx.fillRect((bx + half) * s, (top - lampH) * s, s, lampH * s);
        ctx.fillStyle = root.pal.warm;
        ctx.fillRect((bx - half + 1) * s, (top - lampH) * s, (half * 2 - 1) * s, lampH * s);
        for (let i = 0; i < capH; i++) {
            const w = Math.max(1, Math.round((half + 1) * (1 - i / capH)) + 1);
            ctx.fillStyle = i < capH - 1 ? root.pal.roof : root.pal.ink;
            ctx.fillRect((bx - w) * s, (top - lampH - 1 - i) * s, (w * 2 + 1) * s, s);
        }
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect(bx * s, (top - lampH - capH - 4) * s, s, 4 * s);
    }
    function paintWater(ctx, cols: int, rows: int, horizon: int, bodyX: int): void {
        const s = root.cell;
        const depth = rows - horizon;
        ctx.fillStyle = root.pal.water;
        ctx.fillRect(0, horizon * s, cols * s, depth * s);

        // Deeper water toward the bottom edge.
        const deepStart = horizon + Math.round(depth * 0.45);
        ctx.fillStyle = root.pal.waterDeep;
        for (let y = deepStart; y < rows; y++) {
            const t = (y - deepStart) / Math.max(1, rows - deepStart);
            for (let x = (y & 1); x < cols; x += 2) {
                if (t > 0.55 || (x & 2) === 0)
                    ctx.fillRect(x * s, y * s, s, s);
            }
        }

        // The sun or moon smears down the lake as dashes that thin out.
        if (root.sceneKind !== "fog" && root.sceneKind !== "cloud") {
            ctx.fillStyle = root.pal.glow;
            const span = Math.max(2, Math.round(depth * 0.5));
            for (let i = 0; i < span; i++) {
                if (i % 2 === 1)
                    continue;
                const t = i / span;
                const w = Math.max(1, Math.round(cols * 0.055 * (1 - t)));
                ctx.fillRect(Math.round((bodyX - w) * s), (horizon + 1 + i) * s,
                    (w * 2 + 1) * s, s);
            }
        }

        // Sparse ripple dashes across the lake.
        ctx.fillStyle = root.pal.waterLit;
        for (let r = 0; r < 6; r++) {
            const y = horizon + 2 + r * Math.max(2, Math.round(depth * 0.055));
            if (y >= rows)
                break;
            const count = Math.max(3, 6 - r);
            for (let i = 0; i < count; i++) {
                const x = Math.floor(root.prand(r * 5.7 + i * 3.1) * cols);
                const len = 2 + Math.floor(root.prand(r * 2.3 + i) * 4);
                ctx.fillRect(x * s, y * s, len * s, s);
            }
        }
    }

    function paintRoof(ctx, bx: int, by: int, w: int, roofH: int, color): void {
        const s = root.cell;
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < roofH; i++) {
            const half = Math.round((i + 1) * (w / 2 + 1) / roofH);
            ctx.fillRect((bx + Math.round(w / 2) - half) * s, (by - roofH + i) * s,
                (half * 2 + 1) * s, s);
        }
        ctx.fillStyle = String(color);
        for (let i = 1; i < roofH; i++) {
            const half = Math.round(i * (w / 2) / roofH);
            if (half > 0)
                ctx.fillRect((bx + Math.round(w / 2) - half + 1) * s, (by - roofH + i) * s,
                    (half * 2 - 1) * s, s);
        }
    }

    function drawHouse(ctx, bx: int, by: int, w: int, h: int, wallCol, seed: int): void {
        const s = root.cell;
        const roofH = Math.max(3, Math.round(h * 0.6));
        ctx.fillStyle = String(wallCol);
        ctx.fillRect(bx * s, (by - h) * s, w * s, h * s);
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect(bx * s, (by - h) * s, s, h * s);
        ctx.fillRect((bx + w - 1) * s, (by - h) * s, s, h * s);
        ctx.fillRect(bx * s, (by - 1) * s, w * s, s);
        root.paintRoof(ctx, bx, by - h, w, roofH, root.pal.roof);
        // Lit windows, a few dark ones.
        const colsW = Math.max(1, Math.floor((w - 2) / 4));
        const rowsW = Math.max(1, Math.floor((h - 3) / 5));
        for (let r = 0; r < rowsW; r++) {
            for (let c = 0; c < colsW; c++) {
                const wx = bx + 2 + c * 4;
                const wy = by - h + 2 + r * 4;
                if (wx + 2 > bx + w - 1)
                    continue;
                const lit = root.prand(seed * 5.3 + r * 3.7 + c * 1.9) > 0.32;
                ctx.fillStyle = lit ? root.pal.warm : root.pal.ink;
                ctx.fillRect(wx * s, wy * s, 2 * s, 2 * s);
            }
        }
        if (root.sceneKind === "snow") {
            ctx.fillStyle = root.pal.snow;
            for (let i = 2; i < roofH; i += 2) {
                const half = Math.max(1, Math.round(i * (w / 2) / roofH) - 1);
                ctx.fillRect((bx + Math.round(w / 2) - half) * s, (by - h - roofH + i) * s,
                    (half * 2 + 1) * s, s);
            }
        }
    }

    function drawTower(ctx, bx: int, by: int, w: int, h: int): void {
        const s = root.cell;
        const spire = Math.max(5, Math.round(h * 0.7));
        ctx.fillStyle = root.pal.houseC;
        ctx.fillRect(bx * s, (by - h) * s, w * s, h * s);
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect(bx * s, (by - h) * s, s, h * s);
        ctx.fillRect((bx + w - 1) * s, (by - h) * s, s, h * s);
        ctx.fillRect(bx * s, (by - 1) * s, w * s, s);
        root.paintRoof(ctx, bx - 1, by - h, w + 2, spire, root.pal.roof);
        ctx.fillStyle = root.pal.warm;
        ctx.fillRect((bx + Math.round(w / 2) - 1) * s, (by - h + 2) * s, 2 * s, 2 * s);
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect((bx + Math.round(w / 2)) * s, (by - h + 2) * s, s, s);
    }

    function reflectHouse(ctx, bx: int, by: int, w: int, h: int, rows: int,
        wallCol, seed: int): void {
        const s = root.cell;
        const depth = Math.min(Math.max(0, rows - by - 1), Math.round(h * 1.1));
        if (depth <= 0)
            return;
        ctx.fillStyle = String(wallCol);
        for (let i = 0; i < depth; i++) {
            const y = by + i;
            const shrink = i / depth;
            for (let x = 1; x < w - 1; x++) {
                if (((x + y) & 1) !== 0)
                    continue;
                const edge = shrink * w * 0.35;
                if (x < edge || x > w - 1 - edge)
                    continue;
                ctx.fillRect((bx + x) * s, y * s, s, s);
            }
        }
        ctx.fillStyle = root.pal.warm;
        const litRows = Math.max(1, Math.floor((h - 3) / 5));
        for (let r = 0; r < Math.min(3, litRows); r++) {
            const y = by + 2 + r * 4;
            if (y >= rows)
                break;
            for (let i = 0; i < 2; i++) {
                if (root.prand(seed + r * 2.1 + i) > 0.4)
                    ctx.fillRect((bx + 2 + i * 3) * s, y * s, s, s);
            }
        }
    }

    function paintCoast(ctx, cols: int, rows: int, horizon: int): void {
        const s = root.cell;
        const by = horizon + 1;
        // Wet sand along the waterline under the headland.
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect(0, horizon * s, Math.round(cols * 0.52) * s, s);
        ctx.fillStyle = root.pal.dock;
        for (let x = 0; x < cols; x++) {
            if (((x + horizon) & 1) === 0)
                ctx.fillRect(x * s, horizon * s, s, s);
        }

        // Boathouse on the sand, with its reflection in the water.
        const hx = Math.round(cols * 0.055);
        const hw = Math.round(cols * 0.10);
        const hh = Math.round(horizon * 0.15);
        root.drawHouse(ctx, hx, by, hw, hh, root.pal.houseA, 7);
        root.reflectHouse(ctx, hx, by, hw, hh, rows, root.pal.houseA, 7);

        // A short jetty with a moored boat beside it.
        const px0 = Math.round(cols * 0.175);
        const pw = Math.round(cols * 0.13);
        ctx.fillStyle = root.pal.dock;
        ctx.fillRect(px0 * s, horizon * s, pw * s, s);
        ctx.fillStyle = root.pal.ink;
        for (let i = 0; i < pw; i += 3)
            ctx.fillRect((px0 + i) * s, (horizon + 1) * s, 2 * s, s);
        for (let i = 0; i <= pw; i += Math.max(5, Math.round(pw / 3))) {
            ctx.fillStyle = root.pal.ink;
            ctx.fillRect((px0 + i) * s, horizon * s, s, 3 * s);
        }
        const bx = Math.round(cols * 0.325);
        const boatY = horizon + 2;
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect(bx * s, boatY * s, 9 * s, s * 2);
        ctx.fillRect((bx + 1) * s, (boatY - 1) * s, 7 * s, s);
        ctx.fillStyle = root.pal.houseC;
        ctx.fillRect((bx + 2) * s, boatY * s, 5 * s, s);
        ctx.fillStyle = root.pal.ink;
        ctx.fillRect((bx + 4) * s, (boatY - 5) * s, s, 4 * s);

        // Foam where the sea breaks against the foot of the cliff.
        ctx.fillStyle = root.pal.snow;
        for (let i = 0; i < 11; i++) {
            const x = Math.round(cols * (0.53 + root.prand(i * 4.4) * 0.45));
            const y = horizon - 1 + Math.round(root.prand(i * 2.9));
            if (((x + i) & 1) === 0)
                ctx.fillRect(x * s, y * s, (1 + Math.floor(root.prand(i * 6.1) * 3)) * s, s);
        }

        root.drawLighthouse(ctx, cols, horizon);

        if (root.sceneKind === "snow") {
            ctx.fillStyle = root.pal.snow;
            ctx.fillRect(0, horizon * s, Math.round(cols * 0.52) * s, s);
        }
    }

    // The bottom of the scene fades into the chart plate in flat bands, so
    // the picture hands over to the readout without a noisy seam.
    function paintFade(ctx, cols: int, rows: int, from: real, to: real): void {
        const s = root.cell;
        const y0 = Math.round(rows * from);
        const span = Math.max(1, Math.round(rows * to) - y0);
        ctx.fillStyle = root.fadeColor;
        for (let y = y0; y < rows; y++) {
            const t = Math.max(0, Math.min(1, (y - y0 + 1) / span));
            const a = Math.round(t * 6) / 6;
            if (a <= 0)
                continue;
            ctx.globalAlpha = a;
            ctx.fillRect(0, y * s, cols * s, s);
        }
        ctx.globalAlpha = 1;
    }

    function rock(ctx, cx: int, baseY: int, w: int, h: int): void {
        const s = root.cell;
        for (let i = 0; i < h; i++) {
            const t = i / h;
            const half = Math.max(1, Math.round(w * Math.sqrt(Math.max(0, 1 - t * t))));
            ctx.fillStyle = root.pal.ink;
            ctx.fillRect((cx - half) * s, (baseY - i) * s, (half * 2 + 1) * s, s);
            if (i % 3 === 1 && i < h * 0.8) {
                ctx.fillStyle = root.pal.ridgeLit;
                ctx.fillRect((cx - half + 1) * s, (baseY - i) * s, s, s);
            }
        }
    }

    // Foreground rocks in both corners frame the water the way the pines
    // framed the lake.
    function paintRocks(ctx, cols: int, rows: int): void {
        root.rock(ctx, 0, rows, Math.round(cols * 0.075), Math.round(rows * 0.17));
        root.rock(ctx, Math.round(cols * 0.105), rows, Math.round(cols * 0.040), Math.round(rows * 0.09));
        root.rock(ctx, cols, rows, Math.round(cols * 0.085), Math.round(rows * 0.21));
        root.rock(ctx, Math.round(cols * 0.885), rows, Math.round(cols * 0.045), Math.round(rows * 0.11));
        const s = root.cell;
        ctx.fillStyle = root.pal.pine;
        for (let i = 0; i < 10; i++) {
            const left = i % 2 === 0;
            const x = Math.round(cols * (left ? 0.03 + root.prand(i * 3.1) * 0.10
                : 0.87 + root.prand(i * 3.1) * 0.10));
            const y = rows - Math.round(rows * (0.10 + root.prand(i * 5.7) * 0.06));
            for (let k = 0; k < 3; k++)
                ctx.fillRect((x + k - 1) * s, (y - (k % 2)) * s, s, s);
        }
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

    // Small drifting glints across the water in calm weather.
    function paintGlints(ctx, cols: int, rows: int, horizon: int): void {
        const s = root.cell;
        const depth = rows - horizon;
        if (depth < 6)
            return;
        if (root.sceneKind !== "clear" && root.sceneKind !== "cloud")
            return;
        ctx.fillStyle = root.pal.waterLit;
        for (let i = 0; i < 12; i++) {
            const y = horizon + 3 + Math.floor(root.prand(i * 3.7) * (depth * 0.55));
            const speed = root.animate ? root.tick * (0.05 + root.prand(i * 2.1) * 0.10) : 0;
            const x = Math.floor((root.prand(i * 9.1) * cols + speed) % cols);
            const len = 2 + Math.floor(root.prand(i * 5.3) * 3);
            ctx.fillRect(x * s, y * s, len * s, s);
        }
    }

    // At night the lamp throws a dithered beam out over the water.
    function paintBeam(ctx, cols: int, horizon: int): void {
        const s = root.cell;
        const bx = Math.round(cols * 0.78);
        const base = root.cliffTop(bx, cols, horizon);
        const h = Math.max(16, Math.round(horizon * 0.30));
        const lampY = base - h - Math.max(3, Math.round(h * 0.12));
        const sweep = root.animate ? (root.tick * 0.012) % 1 : 0.3;
        const span = Math.round(cols * 0.52);
        const tilt = 0.06 + sweep * 0.10;
        ctx.fillStyle = root.pal.glow;
        ctx.globalAlpha = 0.62;
        for (let i = 0; i < span; i++) {
            const x = bx - i;
            if (x < 0)
                break;
            const y = lampY + Math.round(i * tilt);
            if (y >= horizon)
                break;
            const near = 1 - i / span;
            if (root.prand(i * 2.7) > 0.35 + near * 0.65)
                continue;
            ctx.fillRect(x * s, y * s, s, s);
            if (near > 0.72)
                ctx.fillRect(x * s, (y + 1) * s, s, s);
        }
        ctx.globalAlpha = 1;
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
                root.paintHeadlands(ctx, cols, horizon);
                root.paintCliff(ctx, cols, horizon);
            }
            const spot = root.bodyCentre(cols, horizon);
            root.paintWater(ctx, cols, rows, horizon, spot.x);
            root.paintCoast(ctx, cols, rows, horizon);
            root.paintRocks(ctx, cols, rows);
            root.paintFade(ctx, cols, rows, 0.87, 1.0);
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
            if (root.night && !Theme.light && root.sceneKind !== "fog")
                root.paintBeam(ctx, cols, horizon);
            root.paintGlints(ctx, cols, rows, horizon);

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
