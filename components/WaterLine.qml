import QtQuick
import "../theme"

// Two-pixel square-wave water line. It steps, it does not glide.
Item {
    id: root

    property color color: Theme.p.aqua
    property color highlight: Theme.p.mint
    property color shade: Theme.p.outline
    property int phase: 0

    implicitHeight: 6

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: false
        renderTarget: Canvas.Image

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (width < 2)
                return;

            for (let x = 0; x < width; x += 2) {
                const y = (Math.floor(x / 8 + root.phase) % 2) * 2;
                ctx.fillStyle = root.color;
                ctx.fillRect(x, y, 2, 2);
                ctx.fillStyle = root.shade;
                ctx.fillRect(x, y + 2, 2, 2);
            }

            ctx.fillStyle = root.highlight;
            for (let x = 8; x < width; x += 24) {
                const y = (Math.floor(x / 8 + root.phase) % 2) * 2;
                ctx.fillRect(x, y, 4, 2);
            }
        }
    }

    Timer {
        interval: 600
        repeat: true
        running: Theme.motion
        onTriggered: {
            root.phase = (root.phase + 1) % 8;
            canvas.requestPaint();
        }
    }

    onWidthChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onHighlightChanged: canvas.requestPaint()
    onShadeChanged: canvas.requestPaint()
}
