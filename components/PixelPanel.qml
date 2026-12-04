import QtQuick

// Stepped-corner panel with a hard pixel border and optional hard shadow.
// No blur, no antialiasing, no fractional coordinates.
Item {
    id: root

    default property alias content: contentItem.data

    property color fillColor: "#17324d"
    property color borderColor: "#2f6a8f"
    property color highlightColor: Qt.lighter(root.fillColor, 1.22)
    property color shadeColor: Qt.darker(root.fillColor, 1.28)
    property color shadowColor: "#060d18"
    property real shadowOpacity: 0.55
    property int shadowOffsetX: 2
    property int shadowOffsetY: 2
    property bool showShadow: true
    property bool showHighlight: true
    property int borderWidth: 2
    property int notch: 4
    property bool notchTop: true
    property bool notchBottom: true
    property int padding: 0

    Item {
        id: contentItem

        anchors.fill: parent
        anchors.margins: root.padding
    }

    Canvas {
        id: canvas

        anchors.fill: parent
        antialiasing: false
        z: -1

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (root.width < 2 || root.height < 2)
                return;

            const w = Math.round(root.width);
            const h = Math.round(root.height);
            const b = root.borderWidth;
            const n = root.notch;

            function path(x, y, pw, ph, pn, top, bottom) {
                const nn = Math.max(0, Math.min(pn, Math.floor(Math.min(pw, ph) / 2)));
                const nt = top ? nn : 0;
                const nb = bottom ? nn : 0;

                ctx.beginPath();
                ctx.moveTo(x + nt, y);
                ctx.lineTo(x + pw - nt, y);
                if (nt > 0) {
                    ctx.lineTo(x + pw - nt, y + nt);
                    ctx.lineTo(x + pw, y + nt);
                } else {
                    ctx.lineTo(x + pw, y);
                }
                ctx.lineTo(x + pw, y + ph - nb);
                if (nb > 0) {
                    ctx.lineTo(x + pw - nb, y + ph - nb);
                    ctx.lineTo(x + pw - nb, y + ph);
                } else {
                    ctx.lineTo(x + pw, y + ph);
                }
                ctx.lineTo(x + nb, y + ph);
                if (nb > 0) {
                    ctx.lineTo(x + nb, y + ph - nb);
                    ctx.lineTo(x, y + ph - nb);
                } else {
                    ctx.lineTo(x, y + ph);
                }
                ctx.lineTo(x, y + nt);
                if (nt > 0) {
                    ctx.lineTo(x + nt, y + nt);
                    ctx.lineTo(x + nt, y);
                } else {
                    ctx.lineTo(x, y);
                }
                ctx.closePath();
            }

            if (root.showShadow) {
                ctx.globalAlpha = root.shadowOpacity;
                ctx.fillStyle = root.shadowColor;
                path(root.shadowOffsetX, root.shadowOffsetY, w, h, n,
                    root.notchTop, root.notchBottom);
                ctx.fill();
                ctx.globalAlpha = 1;
            }

            ctx.fillStyle = root.borderColor;
            path(0, 0, w, h, n, root.notchTop, root.notchBottom);
            ctx.fill();

            const innerN = Math.max(0, n - b);
            ctx.fillStyle = root.fillColor;
            path(b, b, w - b * 2, h - b * 2, innerN,
                root.notchTop, root.notchBottom);
            ctx.fill();

            if (root.showHighlight) {
                const x0 = b + innerN;
                const x1 = w - b - innerN;
                ctx.fillStyle = root.highlightColor;
                ctx.fillRect(x0, b, Math.max(0, x1 - x0), b);
                ctx.fillStyle = root.shadeColor;
                ctx.fillRect(x0, h - b * 2, Math.max(0, x1 - x0), b);
            }
        }
    }

    onFillColorChanged: canvas.requestPaint()
    onBorderColorChanged: canvas.requestPaint()
    onHighlightColorChanged: canvas.requestPaint()
    onShadeColorChanged: canvas.requestPaint()
    onShadowColorChanged: canvas.requestPaint()
    onShadowOpacityChanged: canvas.requestPaint()
    onShadowOffsetXChanged: canvas.requestPaint()
    onShadowOffsetYChanged: canvas.requestPaint()
    onShowShadowChanged: canvas.requestPaint()
    onShowHighlightChanged: canvas.requestPaint()
    onBorderWidthChanged: canvas.requestPaint()
    onNotchChanged: canvas.requestPaint()
    onNotchTopChanged: canvas.requestPaint()
    onNotchBottomChanged: canvas.requestPaint()
}
