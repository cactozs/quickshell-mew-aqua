import QtQuick
import "../../components"
import "../../theme"

// Square action tile of the power plate: a 32px pixel sprite over its
// lowercase label. Hover and keyboard focus share the same fill, the tile
// hops 2px while it owns the cursor, and a dangerous action in its confirm
// step tints the whole tile with the alert role instead of raising it.
Item {
    id: root

    property string label: ""
    property string confirmLabel: "точно?"
    property string icon: ""
    property bool confirming: false
    property bool focused: false
    property int tileHeight: 76

    signal clicked()

    readonly property bool hovered: mouse.containsMouse
    readonly property bool active: root.hovered || root.focused

    implicitWidth: 100
    implicitHeight: root.tileHeight

    Rectangle {
        anchors.fill: parent
        color: root.confirming
            ? Theme.alpha(Theme.alert, 0.2)
            : root.active ? Theme.raised : "transparent"

        Behavior on color {
            enabled: Theme.motion
            ColorAnimation { duration: Theme.animFast }
        }
    }

    transform: Translate {
        y: root.active && Theme.motion ? -Theme.border : 0

        Behavior on y {
            enabled: Theme.motion
            NumberAnimation { duration: Theme.animFast }
        }
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - Theme.s2 * 2
        spacing: Theme.s2

        PixelIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.icon
            pixelSize: 2
            color: root.confirming
                ? Theme.alert
                : root.active ? Theme.text : Theme.muted
            accent: root.confirming ? Theme.alert : Theme.accent
        }

        PixelText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.confirming ? root.confirmLabel : root.label
            pixelSize: Theme.micro
            elide: Text.ElideRight
            color: root.confirming
                ? Theme.alert
                : root.active ? Theme.text : Theme.muted
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
