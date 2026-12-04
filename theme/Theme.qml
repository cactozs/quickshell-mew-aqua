pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import "../services"

// mew.aqua design tokens.
// One logical pixel is two screen pixels. Keep every size on the 4px grid.
Singleton {
    id: root

    readonly property string mode: Settings.themeMode
    readonly property bool motion: Settings.motion

    readonly property var night: ({
        deepest: "#0b1a2b",
        bg: "#10243a",
        surface: "#17324d",
        raised: "#1f4263",
        outline: "#2f6a8f",
        ink: "#0a1220",
        text: "#e6f5ff",
        muted: "#8fb3c8",
        disabled: "#51708a",
        aqua: "#3fd0d4",
        mint: "#7ff0c8",
        pink: "#ff8fb8",
        coral: "#ff7a6b",
        orange: "#ffa63d",
        lemon: "#ffe27a",
        lilac: "#9b8cff",
        error: "#ff5f6d",
        shadow: "#060d18"
    })

    readonly property var day: ({
        deepest: "#c9e8e4",
        bg: "#e4f6f3",
        surface: "#fdf5e4",
        raised: "#fffaf0",
        outline: "#2b4a63",
        ink: "#1d3347",
        text: "#1d3347",
        muted: "#5a7a90",
        disabled: "#8aa6b5",
        aqua: "#2ba8c4",
        mint: "#4fc9a8",
        pink: "#ff6fa5",
        coral: "#ef6a5a",
        orange: "#f29a2e",
        lemon: "#e7b93f",
        lilac: "#7b6fe0",
        error: "#d94a58",
        shadow: "#6a8a94"
    })

    readonly property var p: root.mode === "day" ? root.day : root.night
    readonly property bool light: root.mode === "day"

    // Semantic roles. UI code talks in these, sprites in raw palette values.
    // One accent (aqua) marks anything you can act on, signal (lemon) marks
    // the current selection, alert marks danger. Everything else is neutral.
    readonly property color canvas: root.p.deepest
    readonly property color plate: root.p.surface
    readonly property color raised: root.p.raised
    readonly property color line: root.p.outline
    readonly property color ink: root.p.ink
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
