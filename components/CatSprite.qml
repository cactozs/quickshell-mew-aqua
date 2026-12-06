// The cat as a loaf, drawn after the sleeping ginger tabby: a big round head
// with pink-lined ears, a white muzzle around the pink nose, a striped ginger
// back, a white bib and tucked paws, and a tail curled around the rump. 28x16
// cells of 3px each, facing right; the last
// row holds the contact shadow on the plate.
//
// The bar shows the reference loaf while asleep and switches to the animated
// pixel face when woken or petted. `blinking` swaps the awake face briefly.
import QtQuick

Item {
    id: root

    property string variant: "ginger"
    property string mood: "sleep"       // sleep | awake | happy
    property bool blinking: false
    property int pixelSize: 3

    implicitWidth: 28 * root.pixelSize
    implicitHeight: 16 * root.pixelSize

    readonly property var variants: ({
        ginger: {
            "#": "#d98232",
            "+": "#f4bd72",
            "t": "#f8d49b",
            "s": "#ad5d27",
            "S": "#87431f",
            "-": "#0a1220",
            "o": "#d99a45",
            "i": "#fffaf0",
            "p": "#0a1220",
            "e": "#e78ea4",
            "n": "#f0829c",
            "w": "#fbf4ea",
            "v": "#d6babe",
            "z": "#99060d18"
        },
        cream: {
            "#": "#f3deb5",
            "+": "#fff6dc",
            "s": "#d1b684",
            "S": "#b98f5a",
            "-": "#0a1220",
            "o": "#6ec3ff",
            "i": "#fffaf0",
            "p": "#0a1220",
            "e": "#e8a2b4",
            "n": "#e8a2b4",
            "w": "#fffaf0",
            "v": "#e2d4c6",
            "z": "#99060d18"
        },
        gray: {
            "#": "#8c97a6",
            "+": "#c5ceda",
            "s": "#5f6a7a",
            "S": "#4c5768",
            "-": "#0a1220",
            "o": "#ffd25e",
            "i": "#fffaf0",
            "p": "#0a1220",
            "e": "#e79ab0",
            "n": "#e79ab0",
            "w": "#eef0f4",
            "v": "#c3c8d2",
            "z": "#99060d18"
        },
        black: {
            "#": "#1b1b26",
            "+": "#3a3a52",
            "s": "#0e0e16",
            "S": "#2c2c3e",
            "-": "#0a1220",
            "o": "#9cff7a",
            "i": "#f5f5f7",
            "p": "#0a1220",
            "e": "#c46a80",
            "n": "#c46a80",
            "w": "#f5f5f7",
            "v": "#c9c9d4",
            "z": "#99060d18"
        },
        white: {
            "#": "#f5f5f7",
            "+": "#fffaf0",
            "s": "#c9c9d4",
            "S": "#d8d8e2",
            "-": "#0a1220",
            "o": "#ffd25e",
            "i": "#fffaf0",
            "p": "#0a1220",
            "e": "#ff9aa8",
            "n": "#ff9aa8",
            "w": "#ffffff",
            "v": "#dcdce2",
            "z": "#99060d18"
        }
    })

    readonly property var sleepFrames: [
        // frame 0
        [
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++########ss-.",
            ".............-++--####--ss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+##-+#SS##+www--wwss-..",
            "...-+##-+##SS#SSwwvwww---...",
            "...-+#-++##SS#SSwwvss-......",
            "...-+#-++##SS###wwvss-......",
            "...-+##-++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ],
        // frame 1
        [
            "............................",
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++########ss-.",
            ".............-++--####--ss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+##-+#SS##+www--wwss-..",
            "...-+##-+##SS#SSwwvwww---...",
            "...-+#-++##SS#SSwwvss-......",
            "...-+##-++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ]
    ]

    readonly property var awakeFrames: [
        // frame 0
        [
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++io####ioss-.",
            ".............-++op####opss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+##-+#SS##+www--wwss-..",
            "...-+##-+##SS#SSwwvwww---...",
            "...-+#-++##SS#SSwwvss-......",
            "...-+#-++##SS###wwvss-......",
            "...-+##-++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ],
        // frame 1
        [
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++io####ioss-.",
            ".............-++op####opss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+---+#SS##+www--wwss-..",
            "...-+##-+##SS#SSwwvwww---...",
            "...-+#--++#SS#SSwwvss-......",
            "...-+#--+##SS###wwvss-......",
            "...-+#--++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ]
    ]

    readonly property var blinkFrames: [
        // frame 0
        [
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++########ss-.",
            ".............-++--####--ss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+##-+#SS##+www--wwss-..",
            "...-+##-+##SS#SSwwvwww---...",
            "...-+#-++##SS#SSwwvss-......",
            "...-+#-++##SS###wwvss-......",
            "...-+##-++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ]
    ]

    readonly property var happyFrames: [
        // frame 0
        [
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++-o####o-ss-.",
            ".............-++o-####-oss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+##-+#SS##+www--wwss-..",
            "...-+##-+##SS#SSww-nn----...",
            "...-+#-++##SS#SSwwvss-......",
            "...-+#-++##SS###wwvss-......",
            "...-+##-++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ],
        // frame 1
        [
            "............................",
            "................--....--....",
            "...............-e#-..-#e-...",
            "..............-#ee-..-ee#-..",
            "..............-####--####-..",
            ".............-++#tS##St#ss-.",
            ".............-++-o####o-ss-.",
            ".............-++o-####-oss-.",
            ".....--------#++#wwnnww#ssv-",
            "....-+##-+#SS##+www--wwss-..",
            "...-+##-+##SS#SSww-nn----...",
            "...-+#-++##SS#SSwwvss-......",
            "...-+##-++SS##wwwv---.......",
            "....----++SS#www-++s--......",
            "........--------------......",
            ".........zzzzzzzzzzzzz......"
        ]
    ]


    readonly property var baseFrames: root.mood === "awake"
        ? root.awakeFrames
        : (root.mood === "happy" ? root.happyFrames : root.sleepFrames)

    readonly property var shownFrames: {
        if (!root.blinking || root.mood !== "awake")
            return root.baseFrames;
        return root.blinkFrames;
    }

    Image {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: parent.width
        height: width * (root.mood === "sleep" ? 37 / 96 : 71 / 144)
        source: root.mood === "sleep" ? "cat-loaf.png" : "cat-awake.png"
        fillMode: Image.PreserveAspectFit
        smooth: false
        visible: true
    }

    PixelSprite {
        anchors.fill: parent
        frames: root.shownFrames
        palette: root.variants[root.variant] ?? root.variants.ginger
        pixelSize: root.pixelSize
        animated: true
        fps: root.mood === "happy" ? 4 : 2
        visible: false
    }
}
