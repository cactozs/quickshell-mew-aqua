pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../../components"
import "../../services"
import "../../theme"

// The bar cat: lies on the top edge of the plate, chin on its front paws.
// Asleep by default (breathing, closed eye). Hovering wakes it, it blinks and
// sways its tail; a click is a pet, so it squints, wags and puffs hearts. A
// fresh notification makes it stir for a moment.
Item {
    id: root

    property string variant: "ginger"
    property bool awake: false          // outside wake: caffeine, lock unlock
    property bool hovered: false
    property bool petted: false
    property bool stirred: false        // woke up by a notification
    property bool blinking: false
    property int heartBurst: 0
    property int lastUnread: Notifs.unread

    readonly property bool alert: root.awake || root.hovered || root.petted || root.stirred
    readonly property string mood: root.petted ? "happy" : (root.alert ? "awake" : "sleep")

    // 28x16 cells of 3px. The last sprite row is empty and the cat dips `dip`
    // px into the plate, so it reads as lying over the bar's edge.
    width: 84
    height: 48

    readonly property int bottomGap: 3
    readonly property int dip: 8

    CatSprite {
        id: cat

        anchors.fill: parent
        variant: root.variant
        mood: root.mood
        blinking: root.blinking

        // Breathing is one logical pixel up and down, two seconds per breath.
        SequentialAnimation on y {
            loops: Animation.Infinite
            running: Theme.motion && root.mood === "sleep"

            PauseAnimation { duration: 900 }
            NumberAnimation { from: 0; to: -2; duration: 120 }
            PauseAnimation { duration: 1000 }
            NumberAnimation { from: -2; to: 0; duration: 120 }
        }
    }

    // Hearts puffed when the cat is petted: three small pixel hearts drift up.
    Repeater {
        model: 3

        delegate: PixelSprite {
            id: heart


            required property int index

            readonly property int burst: root.heartBurst

            x: 40 + heart.index * 8
            y: 24
            pixelSize: 2
            animated: false
            opacity: 0
            frames: [[
                "..#.#..",
                "..###..",
                "..###..",
                "...#..."
            ]]
            palette: ({ "#": heart.index === 1 ? Theme.signal : Theme.dot })

            onBurstChanged: {
                if (burst > 0)
                    puff.restart();
            }

            SequentialAnimation {
                id: puff

                PauseAnimation { duration: heart.index * 110 }
                ParallelAnimation {
                    NumberAnimation {
                        target: heart
                        property: "y"
                        from: 22
                        to: -12
                        duration: 900
                    }
                    NumberAnimation {
                        target: heart
                        property: "opacity"
                        from: 1
                        to: 0
                        duration: 900
                    }
                }
            }
        }
    }

    // Blinking: a short closed-eye frame every few seconds while awake.
    Timer {
        id: blinkTimer

        running: root.alert && Theme.motion
        repeat: true
        interval: 3000

        onTriggered: {
            if (root.mood !== "sleep") {
                root.blinking = true;
                blinkOff.restart();
            }
            interval = 2400 + Math.floor(Math.random() * 2800);
        }
    }

    Timer {
        id: blinkOff

        interval: 150
        onTriggered: root.blinking = false
    }

    // The pet reaction: happy face, hearts, then back to whatever it was doing.
    Timer {
        id: petTimer

        interval: 1500
        onTriggered: root.petted = false
    }

    Timer {
        id: stirTimer

        interval: 1400
        onTriggered: root.stirred = false
    }

    // Petting from a key binding: qs ipc call cat pet
    IpcHandler {
        target: "cat"

        function pet(): void { root.pet(); }
    }

    function pet(): void {
        root.petted = true;
        root.heartBurst += 1;
        root.blinking = false;
        petTimer.restart();
    }

    Connections {
        target: Notifs

        function onUnreadChanged(): void {
            if (Notifs.unread > root.lastUnread) {
                root.stirred = true;
                stirTimer.restart();
            }
            root.lastUnread = Notifs.unread;
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.pet()
    }
}
