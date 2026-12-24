import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// One clickable status icon on the bar: hover fill + a hint above the plate.
Item {
    id: root

    property string glyph: "wifi"
    property color tint: Theme.muted
    property color shade: Theme.muted
    property string hint: ""
    property bool hovered: false

    signal clicked()

    width: Theme.control
    height: Theme.control

    Rectangle {
        anchors.fill: parent
        color: root.hovered ? Theme.raised : "transparent"

        Behavior on color {
            enabled: Theme.motion
            ColorAnimation { duration: Theme.animFast }
        }
    }

    PixelIcon {
        anchors.centerIn: parent
        name: root.glyph
        color: root.tint
        accent: root.shade
        pixelSize: 2
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            root.hovered = true;
            Hint.show(root.hint, root);
        }
        onExited: {
            root.hovered = false;
            Hint.hide();
        }
        onClicked: root.clicked()
    }
}
