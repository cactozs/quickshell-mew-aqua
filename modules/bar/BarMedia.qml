import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Now playing in the bar: one quiet line next to the status cluster. Click
// plays/pauses, the wheel skips tracks. The bar decides when it is visible
// (wide enough and a player has a track).
Item {
    id: root

    property bool hovered: false

    // Long titles stop growing here and elide instead of pushing the status
    // cluster off a narrow screen.
    readonly property int maxTextWidth: 240
    // Artist · title when both exist, otherwise whatever the player has.
    readonly property string line: Media.artist !== "" && Media.title !== ""
        ? Media.artist + " · " + Media.title
        : (Media.title !== "" ? Media.title : Media.subtitle)

    implicitWidth: row.implicitWidth + Theme.s1 * 2
    implicitHeight: Theme.control

    Rectangle {
        anchors.fill: parent
        color: root.hovered ? Theme.raised : "transparent"

        Behavior on color {
            enabled: Theme.motion
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Theme.s2

        // Music while playing, pause glyph when the track is on hold: the
        // state reads even without looking at the icon colour.
        PixelIcon {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            name: Media.playing ? "music" : "pause"
            color: Media.playing ? Theme.accent : Theme.muted
            accent: Theme.accent
            pixelSize: 2
        }

        PixelText {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxTextWidth)
            text: root.line
            pixelSize: Theme.body
            color: Media.playing ? Theme.text : Theme.muted
            elide: Text.ElideRight
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            root.hovered = true;
            Hint.show(Media.playing ? "пауза · колесо — трек" : "играть · колесо — трек", root);
        }
        onExited: {
            root.hovered = false;
            Hint.hide();
        }
        onClicked: Media.togglePlaying()
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                Media.next();
            else
                Media.previous();
        }
    }
}
