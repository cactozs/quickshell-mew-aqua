import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

Item {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#071321" }
            GradientStop { position: 0.6; color: "#10243a" }
            GradientStop { position: 1.0; color: "#081625" }
        }
    }

    // bubbles
    Repeater {
        model: [0.15, 0.3, 0.48, 0.7, 0.84]

        Rectangle {
            required property real modelData
            width: 4
            height: 4
            x: Math.round(root.width * modelData)
            color: Theme.p.mint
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
        y: root.height * 0.62
        pixelSize: 3
        variant: "neon"
        flip: false
        opacity: 0.7

        NumberAnimation on x {
            from: -120
            to: root.width + 120
            duration: 26000
            loops: Animation.Infinite
            running: Theme.motion
        }
    }

    FishSprite {
        y: root.height * 0.72
        pixelSize: 2
        variant: "gold"
        flip: true
        opacity: 0.6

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
        spacing: 14

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            family: Theme.displayFont
            pixelSize: 48
            color: Theme.p.lemon
            shadow: true
            shadowColor: Theme.p.ink
            shadowOffset: 2
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dd.MM.yyyy")
            pixelSize: 12
            color: Theme.p.muted
        }

        Item {
            width: 1
            height: 10
        }

        CatSprite {
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: 4
            variant: "ginger"
            awake: LockAuth.busy
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: LockAuth.busy ? "проверяю..." : "экран заблокирован"
            pixelSize: 12
            color: Theme.p.muted
        }

        PixelPanel {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: 46
            notch: 4
            borderWidth: 2
            padding: 0
            showShadow: false
            fillColor: Theme.p.deepest
            borderColor: passwordInput.activeFocus ? Theme.p.aqua : Theme.p.outline

            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                PixelIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "layout"
                    color: Theme.p.aqua
                    accent: Theme.p.mint
                    pixelSize: 2
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 34
                    height: 24

                    PixelText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: passwordInput.text.length === 0
                        text: "пароль"
                        pixelSize: 12
                        color: Theme.p.muted
                    }

                    TextInput {
                        id: passwordInput

                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.p.text
                        font.family: Theme.uiFont
                        font.pixelSize: 14
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        selectionColor: Theme.p.pink
                        selectedTextColor: Theme.p.ink
                        enabled: !LockAuth.busy
                        focus: true
                        text: LockAuth.password
                        onTextChanged: LockAuth.password = text

                        Keys.onReturnPressed: LockAuth.tryUnlock()
                        Keys.onEnterPressed: LockAuth.tryUnlock()

                        cursorDelegate: Rectangle {
                            width: 2
                            height: 16
                            color: Theme.p.pink
                        }
                    }
                }
            }
        }

        PixelText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            text: LockAuth.error !== "" ? LockAuth.error : "enter чтобы войти"
            pixelSize: 10
            color: LockAuth.error !== "" ? Theme.p.coral : Theme.p.muted
            horizontalAlignment: Text.AlignHCenter
        }
    }

    PixelText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        text: "mew.aqua"
        family: Theme.displayFont
        pixelSize: 16
        color: Theme.alpha(Theme.p.text, 0.14)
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
