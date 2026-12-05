// The cat lying on its front paws, seen from the side: a big round head with
// one ear and a pink inner shell, a long low back with a light rim, front paws
// tucked under the chin and a tail that curls up at the rump. 28x16 cells of
// 3px each, facing right; the last row stays empty so the belly sits on the
// plate line.
//
// The bar drives `mood`; `blinking` closes the eye for a frame.
PixelSprite {
    id: root

    property string variant: "ginger"
    property string mood: "sleep"       // sleep | awake | happy
    property bool blinking: false

    readonly property var variants: ({
        ginger: {
            "#": "#e8943a",
            "+": "#f7c27a",
            "s": "#b86a22",
            "-": "#0a1220",
            "o": "#8be26b",
            "i": "#fffaf0",
            "p": "#0a1220",
            "w": "#ff9aa8",
            "n": "#ff9aa8"
        },
        cream: {
            "#": "#f3deb5",
            "+": "#fff6dc",
            "s": "#d1b684",
            "-": "#0a1220",
            "o": "#6ec3ff",
            "i": "#fffaf0",
            "p": "#0a1220",
            "w": "#ff9aa8",
            "n": "#ff9aa8"
        },
        gray: {
            "#": "#8c97a6",
            "+": "#c5ceda",
            "s": "#5f6a7a",
            "-": "#0a1220",
            "o": "#ffd25e",
            "i": "#fffaf0",
            "p": "#0a1220",
            "w": "#ff9aa8",
            "n": "#ff9aa8"
        },
        black: {
            "#": "#1b1b26",
            "+": "#3a3a52",
            "s": "#0e0e16",
            "-": "#0a1220",
            "o": "#9cff7a",
            "i": "#f5f5f7",
            "p": "#0a1220",
            "w": "#c46a80",
            "n": "#c46a80"
        },
        white: {
            "#": "#f5f5f7",
            "+": "#fffaf0",
            "s": "#c9c9d4",
            "-": "#0a1220",
            "o": "#ffd25e",
            "i": "#0a1220",
            "p": "#0a1220",
            "w": "#ff9aa8",
            "n": "#ff9aa8"
        }
    })

    readonly property var sleepFrames: [
        [
            "................----###--...",
            "................-ss#ww##-...",
            ".............-----s##w##--..",
            ".............-s---+#####+--.",
            ".............----+##+++##+--",
            ".............----#########+-",
            ".............-s-+######---#+",
            ".........-------############",
            "......----++++++#######++++#",
            "....---+++#############++nn-",
            "...--++#################ss--",
            "..--+##############-#####---",
            "---+###############+++++++++",
            "-+-s################++++++++",
            "-###sssssssssssssss++++++++-",
            "............................"
        ]
    ]

    readonly property var awakeFrames: [
        [
            "................----###--...",
            "................-ss#ww##-...",
            ".............-----s##w##--..",
            ".............-s---+#####+--.",
            ".............----+##+++##+--",
            ".............----#########+-",
            ".............-s-+######oi##+",
            ".........-------######opo###",
            "......----++++++#######++++#",
            "....---+++#############++nn-",
            "...--++#################ss--",
            "..--+##############-#####---",
            "---+###############+++++++++",
            "-+-s################++++++++",
            "-###sssssssssssssss++++++++-",
            "............................"
        ],
        [
            "................----###--...",
            "................-ss#ww##-...",
            ".............-----s##w##--..",
            ".............-s---+#####+--.",
            ".............----+##+++##+--",
            ".............----#########+-",
            ".............-s-+######oi##+",
            ".........-------######opo###",
            "......----++++++#######++++#",
            "....---+++#############++nn-",
            "...--++#################ss--",
            "----+##############-#####---",
            "-+-+###############+++++++++",
            "-+-s################++++++++",
            "-###sssssssssssssss++++++++-",
            "............................"
        ]
    ]

    readonly property var happyFrames: [
        [
            "................----###--...",
            "................-ss#ww##-...",
            ".............-----s##w##--..",
            ".............-s---+#####+--.",
            ".............----+##+++##+--",
            ".............----#########+-",
            ".............-s-+######---#+",
            ".........-------############",
            "......----++++++#######++++#",
            "....---+++#############++nn-",
            "...--++#################ss--",
            "..--+##############-#####---",
            "---+###############+++++++++",
            "+--s################++++++++",
            "####sssssssssssssss++++++++-",
            "............................"
        ],
        [
            "................----###--...",
            "................-ss#ww##-...",
            ".............-----s##w##--..",
            ".............-s---+#####+--.",
            ".............----+##+++##+--",
            ".............----#########+-",
            ".............-s-+######---#+",
            ".........-------############",
            "......----++++++#######++++#",
            "....---+++#############++nn-",
            "--.--++#################ss--",
            "+---+##############-#####---",
            "+--+###############+++++++++",
            "+--s################++++++++",
            "####sssssssssssssss++++++++-",
            "............................"
        ]
    ]

    // Rows 6-7 hold the eye: open it is an iris with a dark pupil and a glint,
    // closed it is a dash. Blinking swaps just those two rows.
    function closedEyes(rows: var): var {
        const out = rows.slice();
        out[6] = out[6].slice(0, 23) + "---" + out[6].slice(26);
        out[7] = out[7].slice(0, 22) + "###" + out[7].slice(25);
        return out;
    }

    readonly property var baseFrames: root.mood === "awake"
        ? root.awakeFrames
        : (root.mood === "happy" ? root.happyFrames : root.sleepFrames)

    readonly property var shownFrames: {
        if (!root.blinking || root.mood === "sleep")
            return root.baseFrames;
        const out = [];
        for (let i = 0; i < root.baseFrames.length; i++)
            out.push(root.closedEyes(root.baseFrames[i]));
        return out;
    }

    frames: root.shownFrames
    palette: root.variants[root.variant] ?? root.variants.ginger
    pixelSize: 3
    animated: true
    // A sleeping tail barely moves; a happy one wags.
    fps: root.mood === "happy" ? 7 : (root.mood === "sleep" ? 1 : 2)
}
