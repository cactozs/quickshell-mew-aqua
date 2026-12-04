import QtQuick
import Quickshell
import "../../components"
import "../../services"
import "../../theme"

Row {
    id: root

    property string screenName: ""
    property int chipSize: 20

    spacing: Theme.gap

    Repeater {
        model: Niri.workspacesFor(root.screenName)

        Item {
            id: chip

            required property var modelData

            readonly property bool active: modelData.is_focused
            readonly property bool occupied: modelData.active_window_id !== null
            property bool hovered: false

            width: root.chipSize
            height: root.chipSize
            y: hovered && !active ? -2 : 0

            PixelPanel {
                anchors.fill: parent
                notch: 4
                borderWidth: 2
                padding: 0
                showShadow: false
                showHighlight: chip.active
                fillColor: chip.active ? Theme.p.pink
                    : chip.occupied ? Theme.p.raised
                    : Theme.p.surface
                borderColor: chip.active ? Theme.p.pink
                    : chip.occupied ? Theme.p.aqua
                    : Theme.p.outline
            }

            PixelText {
                anchors.centerIn: parent
                text: String(chip.modelData.idx)
                pixelSize: 10
                bold: chip.active
                color: chip.active ? Theme.p.ink : Theme.p.text
                horizontalAlignment: Text.AlignHCenter
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: chip.hovered = true
                onExited: chip.hovered = false
                onClicked: Niri.focusWorkspace(chip.modelData.idx, root.screenName)
            }
        }
    }
}
