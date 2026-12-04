import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"

// Floating panel above the bar: one plate, one 2px shadow, stepped corners,
// Esc to close. No textures over the content.
PanelWindow {
    id: root

    required property ShellScreen modelData

    property bool open: false
    property int panelWidth: 640
    property int panelHeight: 480
    property string panelNamespace: "quickshell:mew-popup"
    property bool takeKeyboardFocus: true
    // Where the plate sits horizontally: centered (clock, launcher) or under
    // the bar button that opened it (quick settings).
    property string anchorSide: "center"          // center | left | right
    property int edgeMargin: Theme.barPadding

    default property alias content: body.data

    signal closeRequested()

    readonly property string screenName: root.modelData.name

    screen: root.modelData
    visible: root.open

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    implicitWidth: root.modelData.width
    implicitHeight: root.modelData.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: root.panelNamespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open && root.takeKeyboardFocus
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Item {
        id: surface

        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.barHeight + Theme.s2
        x: root.anchorSide === "left" ? root.edgeMargin
            : root.anchorSide === "right"
                ? Math.max(root.edgeMargin,
                    root.modelData.width - root.panelWidth - root.edgeMargin)
                : Math.round((root.modelData.width - root.panelWidth) / 2)
        width: root.panelWidth
        height: root.panelHeight

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        PixelPanel {
            anchors.fill: parent
            notch: Theme.notch
            borderWidth: Theme.border
            fillColor: Theme.plate
            borderColor: Theme.line
            showShadow: true
            shadowColor: Theme.shadow
            shadowOffset: Theme.border
        }

        Item {
            id: body

            anchors.fill: parent
            anchors.margins: Theme.s3
        }

        Item {
            anchors.fill: parent
            focus: root.open
            Keys.onEscapePressed: root.closeRequested()
        }
    }
}
