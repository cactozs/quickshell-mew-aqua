import QtQuick
import "../theme"

Item {
    id: root

    property real value: 0
    property color color: Theme.p.aqua
    property string label: ""
    property string icon: ""

    signal moved(real value)

    implicitHeight: 28

    function updateFromX(x: real): void {
        const trackX = 34;
        const width = Math.max(1, root.width - trackX - 42);
        const next = Math.max(0, Math.min(1, (x - trackX) / width));
        root.moved(next);
    }

    PixelIcon {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        color: root.color
        accent: Theme.cool
        pixelSize: 2
        visible: root.icon !== ""
    }

    PixelPanel {
        id: track

        anchors.left: parent.left
        anchors.leftMargin: 34
        anchors.right: valueText.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 16
        notch: 2
        borderWidth: 2
        padding: 0
        showShadow: false
        showHighlight: false
        fillColor: Theme.p.deepest
        borderColor: Theme.p.outline

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 2
            width: Math.max(0, Math.round((parent.width - 4) * Math.max(0, Math.min(1, root.value)) / 2) * 2)
            color: root.color

            Rectangle {
                width: parent.width
                height: 2
                color: Theme.p.mint
                opacity: 0.7
            }
        }

        Rectangle {
            width: 6
            height: 18
            y: -3
            x: Math.max(0, Math.min(parent.width - width,
                Math.round((parent.width - width) * Math.max(0, Math.min(1, root.value)))))
            color: Theme.p.text
            border.width: 2
            border.color: Theme.p.ink
        }
    }

    PixelText {
        id: valueText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        text: Math.round(root.value * 100) + "%"
        pixelSize: 10
        color: Theme.p.muted
        horizontalAlignment: Text.AlignRight
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.updateFromX(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                root.updateFromX(mouse.x);
        }
    }
}
