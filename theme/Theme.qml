pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import "../services"
import "math"

// mew.aqua design tokens.
// One logical pixel is two screen pixels. Keep every size on the 4px grid.
//
// Colors come from the wallpaper through matugen (services/Matugen.qml): the
// Material 3 roles matugen writes are mapped onto the pixel palette below.
// The two hand-built palettes stay as the fallback for a fresh clone before
// the first `matugen image ...`, so the shell never renders colorless.
Singleton {
    id: root

    readonly property string mode: Settings.themeMode
    readonly property bool motion: Settings.motion
    // Palette maths and the hand-built fallbacks live in ColorMath so the
    // tests can load them without the Quickshell plugin.
    readonly property ColorMath colorMath: ColorMath { }

    readonly property var fallbackNight: root.colorMath.fallbackNight
    readonly property var fallbackDay: root.colorMath.fallbackDay

    // Every role buildPalette() produces. Both hand-built fallbacks must cover
    // all of them: a missing key there silently reads as an undefined colour.
    readonly property var paletteRoles: root.colorMath.paletteRoles

    function missingRoles(palette: var): var {
        return root.colorMath.missingRoles(palette);
    }

    function parseHex(value: string): var {
        return root.colorMath.parseHex(value);
    }

    function hex2(v: real): string {
        return root.colorMath.hex2(v);
    }

    function blend(a: string, b: string, t: real): string {
        return root.colorMath.blend(a, b, t);
    }

    function luma(value: string): real {
        return root.colorMath.luma(value);
    }

    function readable(candidate: string, against: string, sibling: string): string {
        return root.colorMath.readable(candidate, against, sibling);
    }

    function buildPalette(fallback: var, m: var, dark: bool): var {
        return root.colorMath.buildPalette(fallback, m, dark);
    }

    Component.onCompleted: {
        for (const [name, palette] of [["fallbackNight", root.fallbackNight],
            ["fallbackDay", root.fallbackDay]]) {
            const gaps = root.missingRoles(palette);
            if (gaps.length > 0)
                console.warn("mew.aqua: " + name + " misses:", gaps.join(", "));
        }
    }

    readonly property var night: root.buildPalette(root.fallbackNight, Matugen.dark, true)
    readonly property var day: root.buildPalette(root.fallbackDay, Matugen.light, false)

    readonly property var p: root.mode === "day" ? root.day : root.night
    readonly property bool light: root.mode === "day"

    // A new wallpaper means a new system palette too (niri, foot, GTK, bat,
    // nvim, zed all derive from these tokens). Debounced: matugen writes the
    // two files one after another.
    Timer {
        id: systemThemeSync

        interval: 400
        onTriggered: {
            if (Settings.systemTheme)
                SystemTheme.applyAll();
        }
    }

    onNightChanged: systemThemeSync.restart()
    onDayChanged: systemThemeSync.restart()
    // Switching day/night flips the system palette to light/dark too.
    onModeChanged: systemThemeSync.restart()

    // Semantic roles. UI code talks in these, sprites in raw palette values.
    // One accent (aqua) marks anything you can act on, signal (lemon) marks
    // the current selection, alert marks danger. Everything else is neutral.
    readonly property color canvas: root.p.deepest
    readonly property color plate: root.p.surface
    // The plate under a widget scene: sinks into the night in the dark theme,
    // stays paper white in the day theme.
    readonly property color widgetPlate: root.light
        ? root.p.deepest
        : root.blend(String(root.shadow), String(root.plate), 0.30)
    // Ink for painted scenes: always dark, whatever the theme calls its text.
    readonly property color paintInk: root.light ? root.p.text : root.p.ink
    readonly property color raised: root.p.raised
    readonly property color line: root.p.outline
    readonly property color ink: root.p.ink
    // A dark edge for hard offsets (key feet, 1px feet of raised blocks).
    // `ink` is the text colour "on accent" and turns white in the day theme,
    // where a foot drawn with it disappears into the cream plate.
    readonly property color edge: root.light ? root.p.text : root.p.ink
    readonly property color scrim: root.p.deepest
    readonly property color text: root.p.text
    readonly property color muted: root.p.muted
    readonly property color disabled: root.p.disabled
    readonly property color accent: root.p.aqua
    readonly property color signal: root.light ? root.p.orange : root.p.lemon
    readonly property color alert: root.p.coral
    readonly property color dot: root.p.pink
    readonly property color shadow: root.p.shadow

    // Night lights turn into ink on cream, so they get their own roles.
    readonly property color clockColor: root.light ? root.p.text : root.signal
    readonly property color attention: root.light ? root.p.text : root.signal
    readonly property color cool: root.light ? root.p.aqua : root.p.mint

    // Spacing scale: everything is 4/8/12/16.
    readonly property int unit: 2
    readonly property int border: 2
    readonly property int notch: 4
    readonly property int s1: 4
    readonly property int s2: 8
    readonly property int s3: 12
    readonly property int s4: 16
    readonly property int gapTight: 4
    readonly property int gapGroup: 12

    // Controls. The bar is one row of 24px controls; panels use 32/36/40.
    readonly property int control: 24
    readonly property int rowH: 32
    readonly property int rowHLoose: 36
    readonly property int listRow: 40
    readonly property int barHeight: Settings.barHeight
    readonly property int barPadding: 12

    // Type scale. Pixel sizes are even; 10 is the smallest legible step.
    readonly property int micro: 10
    readonly property int body: 12
    readonly property int title: 16
    readonly property int clock: 24
    readonly property int hero: 48

    readonly property int animFast: 90
    readonly property int animMed: 160
    readonly property int animSlow: 220

    // Fonts are bundled so the shell looks the same on every machine.
    // Silkscreen has no Cyrillic, so it is only used for digits.
    readonly property string uiFont: pixel.name.length > 0 ? pixel.name : "Pixelify Sans"
    readonly property string headingFont: root.uiFont
    readonly property string displayFont: silkscreen.name.length > 0 ? silkscreen.name : "Silkscreen"
    readonly property string monoFont: mono.name.length > 0 ? mono.name : "Departure Mono"

    // The one allowed width calculation: equal cells inside a gap grid.
    function cellWidth(total: real, columns: int, gap: int): int {
        return Math.floor((total - gap * (columns - 1)) / columns);
    }

    function px(n: int): int {
        return n * root.unit;
    }

    function alpha(color: color, value: real): color {
        return Qt.rgba(color.r, color.g, color.b, value);
    }

    FontLoader {
        id: pixel
        source: Qt.resolvedUrl("../assets/fonts/PixelifySans.ttf")
    }

    FontLoader {
        id: silkscreen
        source: Qt.resolvedUrl("../assets/fonts/Silkscreen-Regular.ttf")
    }

    FontLoader {
        id: mono
        source: Qt.resolvedUrl("../assets/fonts/DepartureMono.otf")
    }
}
