import QtQuick
import "../theme"

// Flat slider: label line above a 4px track, square 8px thumb. No frame.
// Only the track seeks (clicking the label must not slam the value to 0);
// the wheel nudges it by `step`, and `iconAction` turns the icon into a
// button for callers that can mute. valueText overrides the percent readout.
Item {
    id: root

    property real value: 0
    property color color: Theme.accent
    property string label: ""
    property string icon: ""
    property bool iconAction: false
    property real step: 0.05
    property string valueText: ""

    signal moved(real value)
    signal iconClicked()

    implicitHeight: 40

    function clamp(next: real): real {
        return Math.max(0, Math.min(1, next));
    }

    function updateFromX(x: real): void {
        root.moved(root.clamp(x / Math.max(1, root.width)));
    }

    function stepBy(wheelDelta: int): void {
        if (wheelDelta === 0)
            return;
        root.moved(root.clamp(root.value + (wheelDelta > 0 ? root.step : -root.step)));
    }

    Column {
        id: col

        anchors.fill: parent
        spacing: Theme.s1

        Item {
            id: labelRow

            width: parent.width
            height: 16

            PixelIcon {
                id: iconItem

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                name: root.icon
                color: root.iconAction && iconMouse.containsMouse
                    ? Theme.text : Theme.muted
                accent: root.color
                pixelSize: 2
                visible: root.icon !== ""
            }

            PixelText {
                anchors.left: iconItem.visible ? iconItem.right : parent.left
                anchors.leftMargin: iconItem.visible ? Theme.s2 : 0
                anchors.verticalCenter: parent.verticalCenter
                text: root.label
                pixelSize: Theme.micro
                color: Theme.muted
            }

            PixelText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                text: root.valueText !== ""
                    ? root.valueText : Math.round(root.value * 100) + "%"
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.text
                horizontalAlignment: Text.AlignRight
            }
        }

        Item {
            id: track

            width: parent.width
            height: 12

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: Theme.border
                color: Theme.alpha(Theme.line, 0.7)
            }

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(parent.width * Math.max(0, Math.min(1, root.value)) / 2) * 2
                height: 6
                color: root.color
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width,
                    Math.round((parent.width - width) * Math.max(0, Math.min(1, root.value)))))
                width: 8
                height: 12
                color: Theme.text
                border.width: Theme.border
                border.color: Theme.ink
            }
        }
    }

    // The track band takes the drag and the wheel; the label row stays inert.
    MouseArea {
        id: hit

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(20, root.height - labelRow.height - Theme.s1)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        property bool dragging: false

        onPressed: mouse => {
            hit.dragging = true;
            root.updateFromX(mouse.x);
        }
        onPositionChanged: mouse => {
            if (hit.dragging)
                root.updateFromX(mouse.x);
        }
        onReleased: hit.dragging = false
        onCanceled: hit.dragging = false
        onWheel: wheel => root.stepBy(wheel.angleDelta.y)
    }

    // Sits over the icon: mutes without also seeking the slider.
    MouseArea {
        id: iconMouse

        x: 0
        y: 0
        width: 20
        height: labelRow.height
        visible: root.iconAction
        enabled: root.iconAction
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.iconClicked()
        onWheel: wheel => root.stepBy(wheel.angleDelta.y)
    }
}
