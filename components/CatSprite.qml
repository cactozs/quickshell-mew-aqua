import QtQuick
import "../theme"

// A 14x12 cat loaf. Sleeping frames have closed eyes; awake frames open them.
// The bar animates the whole sprite by one logical pixel to fake breathing.
PixelSprite {
    id: root

    property string variant: "ginger"
    property bool awake: false

    readonly property var variants: ({
        ginger: {
            "#": "#e8943a",
            "+": "#f7c27a",
            "s": "#b86a22",
            "-": "#0a1220",
            "o": "#8be26b",
            "n": "#ff9aa8"
        },
        cream: {
            "#": "#f3deb5",
            "+": "#fff6dc",
            "s": "#d1b684",
            "-": "#0a1220",
            "o": "#6ec3ff",
            "n": "#ff9aa8"
        },
        gray: {
            "#": "#8c97a6",
            "+": "#c5ceda",
            "s": "#5f6a7a",
            "-": "#0a1220",
            "o": "#ffd25e",
            "n": "#ff9aa8"
        },
        black: {
            "#": "#1b1b26",
            "+": "#3a3a52",
            "s": "#0e0e16",
            "-": "#0a1220",
            "o": "#9cff7a",
            "n": "#ff9aa8"
        },
        white: {
            "#": "#f5f5f7",
            "+": "#fffaf0",
            "s": "#c9c9d4",
            "-": "#0a1220",
            "o": "#ffd25e",
            "n": "#ff9aa8"
        }
    })

    readonly property var sleepFrames: [[
        "..............",
        "..#........#..",
        ".###......###.",
        ".####....####.",
        ".+##########s.",
        ".##--####--##.",
        ".############.",
        ".#####nn#####.",
        ".#####--#####.",
        ".+##########s.",
        "..########ss..",
        "...###..###..."
    ]]

    // Awake eyes are two pixels tall with the eye colour in the outer corner,
    // so they read as eyes with a glint instead of two dark bars.
    readonly property var awakeFrames: [[
        "..............",
        "..#........#..",
        ".###......###.",
        ".####....####.",
        ".+##########s.",
        ".##o-####-o##.",
        ".##--####--##.",
        ".#####nn#####.",
        ".#####--#####.",
        ".+##########s.",
        "..########ss..",
        "...###..###..."
    ]]

    palette: root.variants[root.variant] ?? root.variants.ginger
    frames: root.awake ? root.awakeFrames : root.sleepFrames
    pixelSize: 2
    animated: false
    fps: 4
}
