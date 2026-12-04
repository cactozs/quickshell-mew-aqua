import QtQuick
import "../../components"
import "../../theme"

// A tiny 72x34 tank in the bar: water line, seaweed, one fish, three bubbles.
Item {
    id: root

    property bool swimmingRight: true
    property string variant: "gold"

    implicitWidth: 72
    implicitHeight: 34
    clip: true

    PixelPanel {
        anchors.fill: parent
        notch: 4
        borderWidth: 2
        padding: 0
        showShadow: false
        showHighlight: false
        fillColor: Theme.p.deepest
        borderColor: Theme.alpha(Theme.p.aqua, 0.55)
    }

    WaterLine {
        anchors.left: parent.left
        anchors.right: parent.right
        y: 4
        height: 6
        opacity: 0.75
    }

    Rectangle {
        x: 6
        y: 20
        width: 2
        height: 10
        color: Theme.p.mint
        opacity: 0.55
    }

    Rectangle {
        x: 4
        y: 22
        width: 2
        height: 4
        color: Theme.p.mint
        opacity: 0.45
    }

    Rectangle {
        x: 8
        y: 24
        width: 2
        height: 4
        color: Theme.p.mint
        opacity: 0.45
    }

    FishSprite {
        x: root.swimmingRight ? 44 : 10
        y: 16
        pixelSize: 2
        variant: root.variant
        flip: root.swimmingRight
        fps: 5

        Behavior on x {
            NumberAnimation {
                duration: 9000
                easing.type: Easing.InOutSine
            }
        }
    }

    Timer {
        interval: 9000
        repeat: true
        running: Theme.motion
        onTriggered: root.swimmingRight = !root.swimmingRight
    }

    Repeater {
        model: [
            { x: 56, delay: 0 },
            { x: 61, delay: 700 },
            { x: 53, delay: 1400 }
        ]

        Rectangle {
            id: bubble

            required property var modelData

            width: 2
            height: 2
            x: modelData.x
            y: 24
            color: Theme.p.mint
            opacity: 0

            SequentialAnimation on y {
                loops: Animation.Infinite
                running: Theme.motion

                PauseAnimation { duration: bubble.modelData.delay }
                NumberAnimation { from: 24; to: 10; duration: 1400 }
                PropertyAction {
                    target: bubble
                    property: "y"
                    value: 24
                }
            }

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                running: Theme.motion

                PauseAnimation { duration: bubble.modelData.delay }
                NumberAnimation { from: 0; to: 0.8; duration: 240 }
                PauseAnimation { duration: 760 }
                NumberAnimation { from: 0.8; to: 0; duration: 400 }
            }
        }
    }
}
