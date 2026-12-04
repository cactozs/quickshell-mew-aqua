import QtQuick
import "../theme"

// Tiny pixel icon set. Grids use:
//   # primary, + accent, - dark outline, o highlight, . transparent
// Each logical pixel is Theme.unit screen pixels.
Item {
    id: root

    property string name: "fish"
    property color color: Theme.text
    property color accent: Theme.accent
    property color dark: Theme.ink
    property color highlight: Theme.cool
    property int pixelSize: 2

    readonly property var icons: ({
        paw: [
            ".##..##.",
            ".##..##.",
            "........",
            "..####..",
            ".######.",
            ".######.",
            "..####..",
            "........"
        ],
        fish: [
            "........",
            "...##...",
            "..####..",
            ".#o####+",
            ".######+",
            "..####..",
            "...##...",
            "........"
        ],
        wifi: [
            "o.......",
            "......##",
            "....####",
            "....####",
            "..######",
            "..######",
            "########",
            "########"
        ],
        volume: [
            "##......",
            "###.....",
            "####..+.",
            "#####.+.",
            "#####.+.",
            "####..+.",
            "###.....",
            "##......"
        ],
        battery: [
            "........",
            "..####..",
            ".#++##.+",
            "######.+",
            ".#++##.+",
            "..####..",
            "........",
            "........"
        ],
        cpu: [
            "..#..#..",
            ".######.",
            "#.####.#",
            "#.#..#.#",
            "#.#..#.#",
            "#.####.#",
            ".######.",
            "..#..#.."
        ],
        ram: [
            "........",
            "########",
            "#.#.#.#.",
            "########",
            "#.#.#.#.",
            "########",
            "........",
            "........"
        ],
        bell: [
            "...##...",
            "..####..",
            ".######.",
            ".######.",
            ".######.",
            "..####..",
            "...##...",
            "....#..."
        ],
        gear: [
            "..#..#..",
            ".######.",
            "..####..",
            "###..###",
            "###..###",
            "..####..",
            ".######.",
            "..#..#.."
        ],
        sun: [
            "...#....",
            ".#.#.#..",
            "..###...",
            "#######.",
            "..###...",
            ".#.#.#..",
            "...#....",
            "........"
        ],
        moon: [
            "...##...",
            "..###...",
            ".###....",
            ".###....",
            ".###....",
            "..###...",
            "...##...",
            "........"
        ],
        bubble: [
            "........",
            "..###...",
            ".#####..",
            ".#####..",
            "..###...",
            "........",
            "........",
            "........"
        ],
        close: [
            "##....##",
            "###..###",
            ".######.",
            "..####..",
            "..####..",
            ".######.",
            "###..###",
            "##....##"
        ],
        power: [
            "...##...",
            "..#..#..",
            ".#....#.",
            ".#....#.",
            ".#....#.",
            ".#....#.",
            "..#..#..",
            "...##..."
        ],
        bluetooth: [
            "...#....",
            "...#.#..",
            "...#..#.",
            "...#.#..",
            "...#....",
            "...#.#..",
            "...#..#.",
            "...#.#.."
        ],
        calendar: [
            ".######.",
            "#......#",
            "#.####.#",
            "#.#..#.#",
            "#.####.#",
            "#......#",
            ".######.",
            "........"
        ],
        mic: [
            "..####..",
            "..####..",
            "..####..",
            "..####..",
            ".######.",
            "..####..",
            "...##...",
            "........"
        ],
        layout: [
            "..####..",
            ".#....#.",
            "#..##..#",
            "#.####.#",
            "#..##..#",
            ".#....#.",
            "..####..",
            "........"
        ],
        search: [
            "..###...",
            ".#...#..",
            "#.....#.",
            "#..o..#.",
            "#.....#.",
            ".#...#..",
            "..###.#.",
            "......##"
        ],
        arrowLeft: [
            "........",
            "...#....",
            "..##....",
            ".###....",
            "####....",
            ".###....",
            "..##....",
            "...#...."
        ],
        arrowRight: [
            "........",
            "....#...",
            "....##..",
            "....###.",
            "....####",
            "....###.",
            "....##..",
            "....#..."
        ],
        lock: [
            "..####..",
            ".#....#.",
            "########",
            "########",
            "####+###",
            "########",
            "########",
            "........"
        ],
        drop: [
            "...#....",
            "..###...",
            "..###...",
            ".#####..",
            ".#####..",
            "..###...",
            "...#....",
            "........"
        ],
        check: [
            "........",
            "......##",
            ".....##.",
            "....##..",
            "#..##...",
            "##.##...",
            ".###....",
            "..#....."
        ]
    })

    readonly property var grid: root.icons[root.name] !== undefined ? root.icons[root.name] : root.icons.fish
    readonly property int cols: root.grid.length > 0 ? root.grid[0].length : 0
    readonly property int rows: root.grid.length

    implicitWidth: root.cols * root.pixelSize
    implicitHeight: root.rows * root.pixelSize

    function colorFor(ch: string): color {
        if (ch === "#")
            return root.color;
        if (ch === "+")
            return root.accent;
        if (ch === "-")
            return root.dark;
        if (ch === "o")
            return root.highlight;
        return "transparent";
    }

    Canvas {
        id: canvas

        anchors.centerIn: parent
        width: root.implicitWidth
        height: root.implicitHeight
        antialiasing: false
        renderTarget: Canvas.Image

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const s = root.pixelSize;
            const data = root.grid;
            for (let y = 0; y < data.length; y++) {
                const row = data[y];
                for (let x = 0; x < row.length; x++) {
                    const ch = row[x];
                    if (ch === "." || ch === " ")
                        continue;
                    ctx.fillStyle = root.colorFor(ch);
                    ctx.fillRect(x * s, y * s, s, s);
                }
            }
        }
    }

    onNameChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onAccentChanged: canvas.requestPaint()
    onDarkChanged: canvas.requestPaint()
    onHighlightChanged: canvas.requestPaint()
    onPixelSizeChanged: canvas.requestPaint()
}
