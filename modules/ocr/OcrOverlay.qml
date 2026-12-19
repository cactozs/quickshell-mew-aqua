import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Frozen screen with a drag rectangle: pick the part to read.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property string screenName: root.modelData.name
    property real x0: 0
    property real y0: 0
    property real x1: 0
    property real y1: 0
    property bool dragging: false

    readonly property rect selection: Qt.rect(
        Math.min(root.x0, root.x1), Math.min(root.y0, root.y1),
        Math.abs(root.x1 - root.x0), Math.abs(root.y1 - root.y0))

    function finish(): void {
        if (!root.dragging)
            return;
        root.dragging = false;
        const r = root.selection;
        if (r.width < 4 || r.height < 4) {
            Ocr.cancel();
            return;
        }
        // Logical drag coordinates -> pixels of the png (scale may be > 1).
        const imgW = shot.implicitWidth > 0 ? shot.implicitWidth : root.width;
        const imgH = shot.implicitHeight > 0 ? shot.implicitHeight : root.height;
        const sx = imgW / root.width;
        const sy = imgH / root.height;
        Ocr.select(Math.round(r.x * sx), Math.round(r.y * sy),
            Math.round(r.width * sx), Math.round(r.height * sy));
    }

    screen: root.modelData
    visible: Ocr.active && Ocr.screen === root.screenName

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    implicitWidth: root.modelData.width
    implicitHeight: root.modelData.height
    color: Theme.scrim
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:mew-ocr"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onVisibleChanged: {
        root.dragging = false;
        root.x0 = 0;
        root.y0 = 0;
        root.x1 = 0;
        root.y1 = 0;
    }

    Image {
        id: shot

        anchors.fill: parent
        source: root.visible && Ocr.shotPath !== ""
            ? "file://" + Ocr.shotPath : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: false
    }

    // Dim what is outside the selection.
    Rectangle {
        x: 0
        y: 0
        width: parent.width
        height: root.selection.y
        color: Theme.scrim
        opacity: 0.55
        visible: root.dragging
    }

    Rectangle {
        x: 0
        y: root.selection.y + root.selection.height
        width: parent.width
        height: parent.height - y
        color: Theme.scrim
        opacity: 0.55
        visible: root.dragging
    }

    Rectangle {
        x: 0
        y: root.selection.y
        width: root.selection.x
        height: root.selection.height
        color: Theme.scrim
        opacity: 0.55
        visible: root.dragging
    }

    Rectangle {
        x: root.selection.x + root.selection.width
        y: root.selection.y
        width: parent.width - x
        height: root.selection.height
        color: Theme.scrim
        opacity: 0.55
        visible: root.dragging
    }

    Rectangle {
        x: root.selection.x
        y: root.selection.y
        width: root.selection.width
        height: root.selection.height
        color: "transparent"
        border.width: Theme.border
        border.color: Theme.accent
        visible: root.dragging
    }

    PixelText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Theme.s4
        visible: !root.dragging
        text: "выдели область · esc отмена"
        pixelSize: Theme.title
        color: Theme.text
        shadow: true
        shadowColor: Theme.ink
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                Ocr.cancel();
                return;
            }
            root.dragging = true;
            root.x0 = mouse.x;
            root.y0 = mouse.y;
            root.x1 = mouse.x;
            root.y1 = mouse.y;
        }

        onPositionChanged: mouse => {
            if (!root.dragging)
                return;
            root.x1 = mouse.x;
            root.y1 = mouse.y;
        }

        onReleased: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.finish();
        }

        onCanceled: root.dragging = false
    }

    Item {
        anchors.fill: parent
        focus: root.visible
        Keys.onEscapePressed: Ocr.cancel()
    }
}
