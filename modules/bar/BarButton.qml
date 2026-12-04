import QtQuick
import "../../components"
import "../../theme"

// 28x28 pixel button used for the launcher, bell and gear. Hover lifts the
// button by one logical pixel; press pushes the icon in by one.
Item {
    id: root

    signal clicked()

    property string icon: "paw"
    property bool active: false
    property bool hovered: false
    property bool pressed: false
    property color tint: active ? Theme.p.pink : Theme.p.text
    property color accent: active ? Theme.p.lemon : Theme.p.aqua

    implicitWidth: 28
    implicitHeight: 28
    y: root.hovered && !root.pressed ? -2 : 0

    PixelPanel {
        anchors.fill: parent
        notch: 4
        borderWidth: 2
        padding: 0
        showShadow: false
        showHighlight: !root.pressed
        fillColor: root.active ? Theme.p.raised : Theme.p.surface
        borderColor: root.active ? Theme.p.pink
            : root.hovered ? Theme.p.aqua
            : Theme.p.outline
    }

    PixelIcon {
        anchors.centerIn: parent
        y: root.pressed ? 1 : 0
        name: root.icon
        color: root.tint
        accent: root.accent
        dark: Theme.p.ink
        pixelSize: 2
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered = true
        onExited: {
            root.hovered = false;
            root.pressed = false;
        }
        onPressedChanged: root.pressed = pressed
        onClicked: root.clicked()
    }
}
