import QtQuick
import "../theme"

// Very quiet diagonal water texture for panel backgrounds. 4-6% opacity,
// 2px segments on a 16px grid; never over text-heavy areas.
Item {
    id: root

    property color color: Theme.p.text
    property real strength: Theme.light ? 0.035 : 0.05

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: false

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (width < 4 || height < 4)
                return;

            ctx.globalAlpha = root.strength;
            ctx.fillStyle = root.color;

            let row = 0;
            for (let y = 6; y < height; y += 16) {
                const shift = (row % 2) * 8;
                for (let x = -shift; x < width; x += 16) {
                    ctx.fillRect(x, y, 8, 2);
                    ctx.fillRect(x + 8, y + 2, 8, 2);
                }
                row++;
            }
        }
    }

    onColorChanged: canvas.requestPaint()
    onStrengthChanged: canvas.requestPaint()
}
