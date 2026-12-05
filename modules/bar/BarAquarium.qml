import QtQuick
import "../../components"
import "../../theme"

// A 56x24 tank in the bar: 2px water line, sand, one weed, one fish.
// Bubbles stay inside the glass.
Item {
    id: root

    property bool swimmingRight: true
    property string variant: "gold"

    implicitWidth: 56
    implicitHeight: Theme.control
    clip: true

    Rectangle {
        anchors.fill: parent
        color: Theme.canvas
        border.width: Theme.border
        border.color: Theme.line
    }

    // Water surface.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.border
        height: Theme.border
        color: Theme.alpha(Theme.accent, 0.45)
    }

    // Sand bed, one shade darker than the glass so the fish has a floor.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.border
        height: 4
        color: Theme.alpha(Theme.signal, 0.22)
    }

    Rectangle {
        x: 5
        y: root.height - Theme.border - 6
        width: 6
        height: 2
        color: Theme.alpha(Theme.signal, 0.45)
    }

    // Weed: three stacked segments, lighter at the tip.
    Rectangle {
        x: 7
        y: 15
        width: 2
        height: 4
        color: Theme.alpha(Theme.cool, 0.55)
    }

    Rectangle {
        x: 5
        y: 13
        width: 2
        height: 3
        color: Theme.alpha(Theme.cool, 0.4)
    }

    Rectangle {
        x: 7
        y: 11
        width: 2
        height: 3
        color: Theme.alpha(Theme.cool, 0.25)
    }

    FishSprite {
        x: root.swimmingRight ? 36 : 4
        y: 6
        pixelSize: 2
        variant: root.variant
        flip: root.swimmingRight
        fps: 5

        Behavior on x {
            NumberAnimation {
                duration: 11000
                easing.type: Easing.InOutSine
            }
        }
    }

    Timer {
        interval: 11000
        repeat: true
        running: Theme.motion
        onTriggered: root.swimmingRight = !root.swimmingRight
    }

    Repeater {
        model: [
            { x: 44, delay: 0 },
            { x: 48, delay: 900 }
        ]

        Rectangle {
            id: bubble

            required property var modelData

            width: 2
            height: 2
            x: modelData.x
            y: 16
            color: Theme.alpha(Theme.cool, 0.7)
            opacity: 0

            SequentialAnimation on y {
                loops: Animation.Infinite
                running: Theme.motion

                PauseAnimation { duration: bubble.modelData.delay }
                NumberAnimation { from: 16; to: 6; duration: 1600 }
                PropertyAction {
                    target: bubble
                    property: "y"
                    value: 16
                }
            }

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                running: Theme.motion

                PauseAnimation { duration: bubble.modelData.delay }
                NumberAnimation { from: 0; to: 0.8; duration: 240 }
                PauseAnimation { duration: 900 }
                NumberAnimation { from: 0.8; to: 0; duration: 420 }
            }
        }
    }
}
