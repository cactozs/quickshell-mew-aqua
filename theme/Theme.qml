pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import "../services"

// mew.aqua design tokens.
// One logical pixel is two screen pixels. Keep every size an even number.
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

    // Theme-aware accents: lemon and mint are night lights, they turn into
    // dark ink / stronger aqua when the background is cream.
    readonly property color clockColor: root.light ? root.p.text : root.p.lemon
    readonly property color attention: root.light ? root.p.text : root.p.lemon
    readonly property color cool: root.light ? root.p.aqua : root.p.mint

    readonly property int unit: 2
    readonly property int border: 2
    readonly property int notch: 4
    readonly property int gap: 4
    readonly property int pad: 8
    readonly property int barHeight: Settings.barHeight
    readonly property int barPadding: 8

    readonly property int textSmall: 10
    readonly property int textBody: 12
    readonly property int textLarge: 16
    readonly property int textClock: 24
    readonly property int textHuge: 32

    readonly property int animFast: 120
    readonly property int animNormal: 180

    // Fonts are bundled so the shell looks the same on every machine.
    readonly property string uiFont: pixel.name.length > 0 ? pixel.name : "Pixelify Sans"
    readonly property string displayFont: silkscreen.name.length > 0 ? silkscreen.name : "Silkscreen"
    readonly property string monoFont: mono.name.length > 0 ? mono.name : "Departure Mono"

    FontLoader {
        id: pixel
        source: Qt.resolvedUrl("../assets/fonts/PixelifySans.ttf")
    }

    FontLoader {
        id: silkscreen
        source: Qt.resolvedUrl("../assets/fonts/Silkscreen-Regular.ttf")
    }

    FontLoader {
        id: silkscreenBold
        source: Qt.resolvedUrl("../assets/fonts/Silkscreen-Bold.ttf")
    }

    FontLoader {
        id: mono
        source: Qt.resolvedUrl("../assets/fonts/DepartureMono.otf")
    }

    function px(n: int): int {
        return n * root.unit;
    }

    function alpha(color: color, value: real): color {
        return Qt.rgba(color.r, color.g, color.b, value);
    }
}
