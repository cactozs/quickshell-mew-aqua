import QtQuick
import "../../components"
import "../../theme"

// Pixel plate for a desktop widget: 2px frame, flat fill, a raised header
// strip with a small icon and name, sharp corners, no blur or shadow.
Item {
    id: root

    default property alias content: body.data

    property string title: ""
    property string icon: ""
    property string meta: ""
    // Full-bleed cards (the weather postcard) skip the header strip and let
    // their content fill the whole plate up to the border.
    property bool bare: false
    property bool dragging: false
    property bool hovered: false

    property color frame: root.dragging
        ? Theme.accent
        : (root.hovered ? Theme.blend(String(Theme.line), String(Theme.accent), 0.4) : Theme.line)

    Behavior on frame {
        enabled: Theme.motion
        ColorAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic }
    }

    PixelPanel {
        anchors.fill: parent
        notch: 0
        borderWidth: Theme.border
        fillColor: Theme.plate
        borderColor: root.frame
        showShadow: false
    }

    Rectangle {
        id: header

        visible: !root.bare
        x: Theme.border
        y: Theme.border
        width: parent.width - Theme.border * 2
        height: 28
        color: Theme.raised

        PixelIcon {
            id: headerIcon

            anchors.left: parent.left
            anchors.leftMargin: Theme.s2
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            color: Theme.muted
            accent: Theme.accent
            pixelSize: 2
        }

        PixelText {
            anchors.left: headerIcon.right
            anchors.leftMargin: Theme.s2
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.text
        }

        PixelText {
            id: metaText

            anchors.right: parent.right
            anchors.rightMargin: Theme.s2
            anchors.verticalCenter: parent.verticalCenter
            visible: root.meta !== ""
            text: root.meta
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            width: Math.min(implicitWidth, parent.width * 0.5)
        }

        // Drag cue: the header is the grip.
        PixelText {
            anchors.right: metaText.visible ? metaText.left : parent.right
            anchors.rightMargin: Theme.s2
            anchors.verticalCenter: parent.verticalCenter
            text: "::"
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.disabled
        }
    }

    Item {
        id: body

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: root.bare ? parent.top : header.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.border
        anchors.rightMargin: Theme.border
        anchors.topMargin: root.bare ? Theme.border : 0
        anchors.bottomMargin: Theme.border
    }
}
