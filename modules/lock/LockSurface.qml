import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// The aquarium window: stepped water bands, an inner bezel, one cat and the
// password line. No smooth gradients.
Item {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    readonly property color bandTop: Theme.p.bg
    readonly property color bandMid: Theme.p.deepest
    readonly property color bandDeep: Theme.canvas

    Rectangle {
        anchors.fill: parent
        color: root.bandDeep
    }

    Canvas {
        id: water

        anchors.fill: parent
        antialiasing: false

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()

        Connections {
            target: Theme
            function onModeChanged(): void {
                water.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            const y1 = Math.round(h * 0.34);
            const y2 = Math.round(h * 0.62);
            const y3 = Math.round(h * 0.82);

            ctx.clearRect(0, 0, w, h);
            ctx.fillStyle = root.bandTop;
            ctx.fillRect(0, 0, w, y1);
            ctx.fillStyle = root.bandMid;
            ctx.fillRect(0, y1, w, y2 - y1);
            ctx.fillStyle = root.bandDeep;
            ctx.fillRect(0, y2, w, y3 - y2);
            ctx.fillStyle = Theme.light ? Theme.raised : Theme.p.bg;
            ctx.fillRect(0, y3, w, h - y3);

            // 2px checker at the band edges: the pixel-art way to blend.
            const dither = 8;
            const rows = [
                { y: y1, a: root.bandTop, b: root.bandMid },
                { y: y2, a: root.bandMid, b: root.bandDeep },
                { y: y3, a: root.bandDeep, b: Theme.light ? Theme.raised : Theme.p.bg }
            ];
            for (const row of rows) {
                for (let y = row.y - dither; y < row.y + dither; y += 2) {
                    for (let x = 0; x < w; x += 2) {
                        const above = y < row.y;
                        const odd = ((x / 2) + (y / 2)) % 2 === 0;
                        ctx.fillStyle = (above === odd) ? row.a : row.b;
                        ctx.fillRect(x, y, 2, 2);
                    }
                }
            }
        }
    }

    // Aquarium bezel: one 2px frame, 16px from the edge.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 16
        color: "transparent"
        border.width: Theme.border
        border.color: Theme.alpha(Theme.line, 0.7)
    }

    Repeater {
        model: [0.15, 0.3, 0.48, 0.7, 0.84]

        Rectangle {
            required property real modelData
            width: 4
            height: 4
            x: Math.round(root.width * modelData)
            color: Theme.cool
            opacity: 0.25

            NumberAnimation on y {
                from: root.height - 80
                to: 80
                duration: 9000 + Math.round(modelData * 5000)
                loops: Animation.Infinite
                running: Theme.motion
            }
        }
    }

    FishSprite {
        y: root.height * 0.68
        pixelSize: 3
        variant: "neon"
        flip: false
        opacity: 0.5

        NumberAnimation on x {
            from: -120
            to: root.width + 120
            duration: 26000
            loops: Animation.Infinite
            running: Theme.motion
        }
    }

    FishSprite {
        y: root.height * 0.78
        pixelSize: 2
        variant: "gold"
        flip: true
        opacity: 0.4

        NumberAnimation on x {
            from: root.width + 120
            to: -120
            duration: 22000
            loops: Animation.Infinite
            running: Theme.motion
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.s2

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            family: Theme.displayFont
            pixelSize: Theme.hero
            color: Theme.clockColor
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dd.MM.yyyy")
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
        }

        Rule {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 120
        }

        CatSprite {
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: 3
            variant: "ginger"
            mood: LockAuth.busy ? "awake" : "sleep"
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: LockAuth.busy ? "проверяю..." : "экран заблокирован"
            pixelSize: Theme.micro
            color: Theme.muted
        }

        Item {
            id: field

            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: 34

            PixelIcon {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                color: passwordInput.activeFocus ? Theme.accent : Theme.muted
                accent: Theme.muted
                pixelSize: 2
            }

            PixelText {
                anchors.left: passwordInput.left
                anchors.verticalCenter: parent.verticalCenter
                visible: passwordInput.text.length === 0
                text: "пароль"
                pixelSize: Theme.body
                color: Theme.muted
            }

            TextInput {
                id: passwordInput

                anchors.left: parent.left
                anchors.leftMargin: 26
                anchors.right: parent.right
                anchors.bottom: fieldRule.top
                anchors.bottomMargin: Theme.s1
                height: 22
                clip: true

                color: Theme.text
                font.family: Theme.uiFont
                font.pixelSize: Theme.title
                font.hintingPreference: Font.PreferFullHinting
                renderType: Text.NativeRendering
                echoMode: TextInput.Password
                passwordCharacter: "•"
                selectionColor: Theme.dot
                selectedTextColor: Theme.ink
                enabled: !LockAuth.busy
                focus: true
                text: LockAuth.password
                onTextChanged: LockAuth.password = text

                Keys.onReturnPressed: LockAuth.tryUnlock()
                Keys.onEnterPressed: LockAuth.tryUnlock()

                cursorDelegate: Rectangle {
                    width: 2
                    height: 16
                    color: Theme.dot
                }
            }

            Rectangle {
                id: fieldRule

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Theme.border
                color: passwordInput.activeFocus ? Theme.accent : Theme.line
            }
        }

        // The bar's layout chip is behind the lock surface, so mirror the
        // current xkb layout here: a locked session still has to type a
        // password, and the layout can be the wrong one.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.s1
            visible: Compositor.currentLayout !== ""

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "layout"
                pixelSize: 2
                color: Theme.muted
                accent: Theme.muted
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "раскладка"
                pixelSize: Theme.micro
                color: Theme.muted
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: Compositor.currentLayout.toUpperCase()
                pixelSize: Theme.micro
                color: Theme.accent
                bold: true
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.s1
            visible: LockAuth.error === ""

            KeyCap { text: "enter" }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "чтобы войти"
                pixelSize: Theme.micro
                color: Theme.muted
            }
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            visible: LockAuth.error !== ""
            text: LockAuth.error
            pixelSize: Theme.micro
            color: Theme.alert
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Connections {
        target: LockAuth
        function onPasswordChanged(): void {
            if (passwordInput.text !== LockAuth.password)
                passwordInput.text = LockAuth.password;
        }
    }

    Component.onCompleted: passwordInput.forceActiveFocus()
}
