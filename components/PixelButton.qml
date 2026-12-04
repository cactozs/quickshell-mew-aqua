import QtQuick
import "../theme"

// Small text button: raised at rest, pressed in by one logical pixel.
Item {
    id: root

    property string text: "ok"
    property bool active: false
    property bool hovered: false
    property bool pressed: false

    signal clicked()

    implicitWidth: Math.max(56, label.implicitWidth + 20)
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

    PixelText {
        id: label

        anchors.centerIn: parent
        y: root.pressed ? 1 : 0
        text: root.text
        pixelSize: 12
        bold: root.active
        color: root.active ? (Theme.light ? Theme.p.ink : Theme.p.lemon) : Theme.p.text
        horizontalAlignment: Text.AlignHCenter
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
