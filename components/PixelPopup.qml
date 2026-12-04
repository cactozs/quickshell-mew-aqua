import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"

// Shared floating panel: bottom-centered above the bar, hard shadow, stepped
// corners, Esc to close. Content goes into the default property (the padded
// body item).
PanelWindow {
    id: root

    required property ShellScreen modelData

    property bool open: false
    property int panelWidth: 640
    property int panelHeight: 480
    property string panelNamespace: "quickshell:mew-popup"
    property bool takeKeyboardFocus: true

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

        x: Math.round((parent.width - width) / 2)
        y: parent.height - height - Theme.barHeight - 10
        width: root.panelWidth
        height: root.panelHeight

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        PixelPanel {
            anchors.fill: parent
            notch: 4
            borderWidth: 2
            padding: 0
            fillColor: Theme.p.surface
            borderColor: Theme.p.aqua
            highlightColor: Qt.lighter(Theme.p.surface, 1.18)
            shadeColor: Qt.darker(Theme.p.surface, 1.24)
            shadowColor: Theme.p.shadow
            shadowOpacity: 0.65
            shadowOffsetX: 4
            shadowOffsetY: 4
        }

        WaterTexture {
            anchors.fill: parent
            anchors.margins: 2
            strength: Theme.light ? 0.03 : 0.045
        }

        Item {
            id: body

            anchors.fill: parent
            anchors.margins: 14
        }

        Item {
            anchors.fill: parent
            focus: root.open
            Keys.onEscapePressed: root.closeRequested()
        }
    }

    Connections {
        target: root

        function onOpenChanged(): void {
            if (root.open)
                rise.restart();
        }
    }

    SequentialAnimation {
        id: rise

        PropertyAction { target: surface; property: "y"; value: 16 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: surface; property: "y"; value: 12 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: surface; property: "y"; value: 8 }
    }
}
