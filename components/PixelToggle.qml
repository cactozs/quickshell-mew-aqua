import QtQuick
import "../theme"

Item {
    id: root

    property bool checked: false
    property string label: ""
    property string detail: ""

    signal toggled()

    implicitWidth: 200
    implicitHeight: 32

    Row {
        anchors.fill: parent
        spacing: 10

        Item {
            width: 36
            height: 18
            anchors.verticalCenter: parent.verticalCenter

            PixelPanel {
                anchors.fill: parent
                notch: 4
                borderWidth: 2
                padding: 0
                showShadow: false
                showHighlight: false
                fillColor: root.checked ? Theme.alpha(Theme.p.aqua, 0.25) : Theme.p.deepest
                borderColor: root.checked ? Theme.p.aqua : Theme.p.outline
            }

            Rectangle {
                width: 10
                height: 10
                y: 4
                x: root.checked ? 22 : 4
                color: root.checked ? Theme.p.aqua : Theme.p.muted
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 50
            spacing: 2

            PixelText {
                width: parent.width
                text: root.label
                pixelSize: 11
                color: Theme.p.text
                elide: Text.ElideRight
            }

            PixelText {
                width: parent.width
                visible: root.detail !== ""
                text: root.detail
                pixelSize: 10
                color: Theme.p.muted
                elide: Text.ElideRight
            }
        }
    }
}
