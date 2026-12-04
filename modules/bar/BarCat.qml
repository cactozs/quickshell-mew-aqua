import QtQuick
import "../../components"
import "../../theme"

// The bar cat: a loaf on the top edge. Breathing is one logical pixel up and
// down, two seconds per breath, no easing.
Item {
    id: root

    property string variant: "ginger"
    property bool awake: false

    implicitWidth: 28
    implicitHeight: 24

    CatSprite {
        id: cat

        anchors.fill: parent
        pixelSize: 2
        variant: root.variant
        awake: root.awake

        SequentialAnimation on y {
            loops: Animation.Infinite
            running: Theme.motion

            PauseAnimation { duration: 900 }
            NumberAnimation { from: 0; to: -2; duration: 120 }
            PauseAnimation { duration: 1000 }
            NumberAnimation { from: -2; to: 0; duration: 120 }
        }
    }
}
