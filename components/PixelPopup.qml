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
    // Left edge of the plate in screen coordinates, for popups that follow a
    // bar widget (tray menus). -1 uses anchorSide instead.
    property int anchorX: -1

    readonly property int plateX: {
        const wide = root.modelData.width;
        const edge = root.edgeMargin;
        const far = Math.max(edge, wide - root.panelWidth - edge);
        if (root.anchorX >= 0)
            return Math.min(Math.max(edge, root.anchorX), far);
        if (root.anchorSide === "left")
            return edge;
        if (root.anchorSide === "right")
            return far;
        return Math.max(0, Math.min(Math.round((wide - root.panelWidth) / 2), far));
    }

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
        x: root.plateX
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
