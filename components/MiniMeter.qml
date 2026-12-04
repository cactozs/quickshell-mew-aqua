import QtQuick
import "../theme"

// Compact CPU/RAM gauge: a pixel icon next to a tiny vertical tank.
Item {
    id: root

    property real value: 0
    property color color: Theme.p.aqua
    property string icon: "cpu"

    implicitWidth: 24
    implicitHeight: 20

    PixelIcon {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        color: Theme.p.muted
        accent: root.color
        dark: Theme.p.ink
        pixelSize: 2
    }

    Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 18
        color: Theme.p.deepest

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: 4
            height: Math.round(parent.height * Math.max(0, Math.min(1, root.value)) / 2) * 2
            color: root.color

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 2
                color: Theme.p.mint
                visible: parent.height > 2
            }
        }
    }
}
