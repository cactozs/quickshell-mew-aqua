import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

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

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:mew-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    color: Theme.p.deepest

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.p.deepest }
            GradientStop { position: 0.55; color: Theme.p.bg }
            GradientStop { position: 1.0; color: Theme.light ? "#b8ddd8" : "#081625" }
        }
    }

    // soft light shafts
    Repeater {
        model: [0.12, 0.28, 0.46, 0.72]

        Rectangle {
            required property real modelData
            x: Math.round(root.width * modelData)
            y: 0
            width: 48
            height: root.height * 0.7
            color: Theme.alpha(Theme.cool, 0.035)
            rotation: 8
            visible: Settings.waterDecor
        }
    }

    // sand
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 90
        color: Theme.light ? "#d8c9a0" : "#1a2d2a"
        visible: Settings.waterDecor
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 84
        height: 6
        color: Theme.light ? "#c8b88c" : "#223a36"
        visible: Settings.waterDecor
    }

    // seaweed
    Repeater {
        model: [
            { x: 0.08, h: 70, c: Theme.p.mint },
            { x: 0.14, h: 52, c: Theme.p.good },
            { x: 0.82, h: 64, c: Theme.p.mint },
            { x: 0.88, h: 44, c: Theme.p.good }
        ]

        Item {
            required property var modelData
            x: Math.round(root.width * modelData.x)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 86
            width: 16
            height: modelData.h
            visible: Settings.waterDecor

            Repeater {
                model: Math.floor(parent.height / 8)

                Rectangle {
                    required property int index
                    width: 4
                    height: 8
                    x: (index % 2 === 0) ? 4 : 8
                    y: parent.height - (index + 1) * 8
                    color: modelData.c
                    opacity: 0.55
                }
            }
        }
    }

    // fish
    Repeater {
        model: [
            { variant: "gold",  y: 0.28, size: 3, dur: 24000, from: -120, to: 1.1, flip: false },
            { variant: "neon",  y: 0.42, size: 2, dur: 18000, from: 1.1, to: -120, flip: true },
            { variant: "betta", y: 0.58, size: 3, dur: 28000, from: -140, to: 1.1, flip: false },
            { variant: "clown", y: 0.68, size: 2, dur: 21000, from: 1.1, to: -120, flip: true }
        ]

        FishSprite {
            required property var modelData
            visible: Settings.fishDecor
            y: Math.round(root.height * modelData.y)
            pixelSize: modelData.size
            variant: modelData.variant
            flip: modelData.flip
            opacity: 0.85

            NumberAnimation on x {
                from: modelData.from < 0 ? modelData.from : root.width + 20
                to: modelData.to < 0 ? -120 : root.width + 40
                duration: modelData.dur
                loops: Animation.Infinite
                running: Settings.fishDecor && Theme.motion
            }
        }
    }

    // bubbles
    Repeater {
        model: [0.18, 0.35, 0.55, 0.63, 0.86]

        Rectangle {
            required property real modelData
            width: 4
            height: 4
            x: Math.round(root.width * modelData)
            color: Theme.p.mint
            opacity: 0.35
            visible: Settings.waterDecor

            NumberAnimation on y {
                from: root.height - 100
                to: 40
                duration: 9000 + Math.round(modelData * 4000)
                loops: Animation.Infinite
                running: Settings.waterDecor && Theme.motion
            }
        }
    }

    // little cat on the "shelf" near bottom-right
    Item {
        visible: Settings.catDecor
        anchors.right: parent.right
        anchors.rightMargin: 140
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 86
        width: 48
        height: 48

        CatSprite {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: 4
            variant: "ginger"
            awake: false
        }
    }

    PixelText {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        text: "mew.aqua"
        family: Theme.displayFont
        pixelSize: 16
        color: Theme.alpha(Theme.p.text, 0.12)
    }
}
