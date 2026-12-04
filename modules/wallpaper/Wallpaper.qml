import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Banded aquarium wallpaper: hard water steps with 2px dithering, sand,
// weed, three fish, bubbles and the cat on its shelf. No smooth gradients.
PanelWindow {
    id: root

    required property ShellScreen modelData

    screen: modelData
    visible: Settings.wallpaper

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    implicitWidth: root.modelData.width
    implicitHeight: root.modelData.height
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:mew-wallpaper"
    // A wallpaper lives on the background layer. A running wallpaper daemon
    // (awww) shares it; stop the daemon to see the aquarium instead.
    WlrLayershell.layer: WlrLayer.Background
    color: Theme.canvas

    readonly property color waterTop: Theme.p.bg
    readonly property color waterMid: Theme.p.deepest
    readonly property color sand: Theme.light ? "#d8c9a0" : "#1a2d2a"
    readonly property color sandTop: Theme.light ? "#c8b88c" : "#223a36"

    Canvas {
        id: water

        anchors.fill: parent
        antialiasing: false

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: Theme
            function onModeChanged(): void {
                water.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            const edges = [Math.round(h * 0.3), Math.round(h * 0.55), Math.round(h * 0.75)];
            const colors = [root.waterTop, Theme.p.bg, root.waterMid, root.waterMid];

            ctx.clearRect(0, 0, w, h);

            let y = 0;
            for (let i = 0; i < colors.length; i++) {
                const next = i < edges.length ? edges[i] : h;
                ctx.fillStyle = colors[i];
                ctx.fillRect(0, y, w, next - y);
                y = next;
            }

            const dither = 10;
            for (let e = 0; e < edges.length; e++) {
                for (let row = edges[e] - dither; row < edges[e] + dither; row += 2) {
                    const above = row < edges[e];
                    for (let x = 0; x < w; x += 2) {
                        const odd = ((x / 2) + (row / 2)) % 2 === 0;
                        ctx.fillStyle = (above === odd) ? colors[e] : colors[e + 1];
                        ctx.fillRect(x, row, 2, 2);
                    }
                }
            }
        }
    }

    // Sand shelf and its 2px edge.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 72
        color: root.sand
        visible: Settings.waterDecor
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 72
        height: 4
        color: root.sandTop
        visible: Settings.waterDecor
    }

    // Weed: 2px stalks with short leaves.
    Repeater {
        model: [
            { x: 0.07, h: 96 },
            { x: 0.12, h: 64 },
            { x: 0.83, h: 84 },
            { x: 0.9, h: 56 }
        ]

        Item {
            required property var modelData

            x: Math.round(root.width * modelData.x)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 70
            width: 10
            height: modelData.h
            visible: Settings.waterDecor

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 2
                height: parent.height
                color: Theme.alpha(Theme.cool, 0.45)
            }

            Repeater {
                model: Math.floor(parent.height / 16)

                Rectangle {
                    required property int index
                    width: index % 2 === 0 ? 6 : 4
                    height: 2
                    x: index % 2 === 0 ? 2 : 4
                    y: parent.height - (index + 1) * 16
                    color: Theme.alpha(Theme.cool, 0.4)
                }
            }
        }
    }

    Repeater {
        model: [
            { variant: "gold", y: 0.28, size: 3, dur: 30000, fromLeft: true, opacity: 0.55 },
            { variant: "neon", y: 0.45, size: 2, dur: 24000, fromLeft: false, opacity: 0.45 },
            { variant: "betta", y: 0.62, size: 3, dur: 34000, fromLeft: true, opacity: 0.4 }
        ]

        FishSprite {
            required property var modelData

            visible: Settings.fishDecor
            y: Math.round(root.height * modelData.y)
            pixelSize: modelData.size
            variant: modelData.variant
            flip: !modelData.fromLeft
            opacity: modelData.opacity

            NumberAnimation on x {
                from: modelData.fromLeft ? -120 : root.width + 20
                to: modelData.fromLeft ? root.width + 40 : -120
                duration: modelData.dur
                loops: Animation.Infinite
                running: Settings.fishDecor && Theme.motion
            }
        }
    }

    Repeater {
        model: [0.18, 0.35, 0.55, 0.66, 0.88]

        Rectangle {
            required property real modelData
            width: 4
            height: 4
            x: Math.round(root.width * modelData)
            color: Theme.cool
            opacity: 0.3
            visible: Settings.waterDecor

            NumberAnimation on y {
                from: root.height - 90
                to: 40
                duration: 10000 + Math.round(modelData * 5000)
                loops: Animation.Infinite
                running: Settings.waterDecor && Theme.motion
            }
        }
    }

    // The cat on its shelf, bottom right.
    Item {
        visible: Settings.catDecor
        anchors.right: parent.right
        anchors.rightMargin: 120
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 72
        width: 56
        height: 48

        CatSprite {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: 4
            variant: "ginger"
            awake: false
        }
    }
}
