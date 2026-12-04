import QtQuick
import "../../components"
import "../../theme"

// A 56x24 tank in the bar: 2px water line, two weed stalks, one fish.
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

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.border
        height: Theme.border
        color: Theme.alpha(Theme.accent, 0.45)
    }

    Rectangle {
        x: 6
        y: 12
        width: 2
        height: 8
        color: Theme.alpha(Theme.cool, 0.5)
    }

    Rectangle {
        x: 4
        y: 14
        width: 2
        height: 4
        color: Theme.alpha(Theme.cool, 0.35)
    }

    FishSprite {
        x: root.swimmingRight ? 34 : 8
        y: 8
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
