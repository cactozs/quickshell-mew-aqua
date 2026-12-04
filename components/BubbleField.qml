import QtQuick
import "../theme"

// A few slow bubbles for water zones. Small, square, no glow.
Item {
    id: root

    property color color: Theme.p.mint
    property var bubbles: [
        { x: 0.12, size: 4, duration: 6200 },
        { x: 0.33, size: 2, duration: 4800 },
        { x: 0.58, size: 4, duration: 7400 },
        { x: 0.81, size: 2, duration: 5600 }
    ]

    Repeater {
        model: root.bubbles

        Rectangle {
            id: bubble

            required property var modelData

            x: Math.round(root.width * modelData.x)
            width: modelData.size
            height: modelData.size
            color: root.color
            opacity: 0.55

            NumberAnimation on y {
                from: root.height + 4
                to: -6
                duration: bubble.modelData.duration
                loops: Animation.Infinite
                running: Theme.motion
            }
        }
    }
}
