import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Now playing block for quick settings: title, artist, a 4px progress line and
// the transport buttons. Disappears completely when no player has a track.
Column {
    id: root

    visible: Media.hasTrack
    spacing: Theme.s2

    Row {
        width: parent.width
        spacing: Theme.s2

        PixelIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: "music"
            color: Media.playing ? Theme.accent : Theme.muted
            accent: Theme.accent
            pixelSize: 2
        }

        Column {
            id: textBox

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 16 - Theme.s2 * 2 - buttons.width
            spacing: 2

            PixelText {
                width: parent.width
                text: Media.title !== "" ? Media.title : "—"
                pixelSize: Theme.body
                bold: true
                color: Theme.text
                elide: Text.ElideRight
            }

            PixelText {
                width: parent.width
                visible: Media.subtitle !== ""
                text: Media.subtitle
                pixelSize: Theme.micro
                color: Theme.muted
                elide: Text.ElideRight
            }
        }

        Row {
            id: buttons

            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s1

            PixelButton {
                width: 24
                height: 24
                icon: "prev"
                visible: Media.canPrevious
                onClicked: Media.previous()
            }

            PixelButton {
                width: 24
                height: 24
                icon: Media.playing ? "pause" : "play"
                visible: Media.canToggle
                onClicked: Media.togglePlaying()
            }

            PixelButton {
                width: 24
                height: 24
                icon: "next"
                visible: Media.canNext
                onClicked: Media.next()
            }
        }
    }

    Item {
        width: parent.width
        height: 14

        Item {
            id: track

            anchors.left: parent.left
            anchors.right: time.left
            anchors.rightMargin: Theme.s2
            anchors.verticalCenter: parent.verticalCenter
            height: 14

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: Theme.border
                color: Theme.alpha(Theme.line, 0.7)
            }

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(parent.width * Media.progress / 2) * 2
                height: 6
                color: Media.playing ? Theme.accent : Theme.muted
            }
        }

        PixelText {
            id: time

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Media.clock(Media.position) + " / " + Media.clock(Media.length)
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
        }
    }
}
