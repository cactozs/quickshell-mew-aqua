import QtQuick
import Quickshell
import "../../components"
import "../../services"
import "../../theme"

// Digits only: Silkscreen has no Cyrillic. Date sits in mono next to it.
Item {
    id: root

    signal clicked()

    property bool hovered: false

    implicitWidth: row.implicitWidth + Theme.s3 * 2
    implicitHeight: row.implicitHeight

    Rectangle {
        anchors.fill: parent
        color: root.hovered ? Theme.raised : "transparent"

        Behavior on color {
            enabled: Theme.motion
            ColorAnimation { duration: Theme.animFast }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Theme.s2

        PixelText {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, Settings.clock24h ? "HH:mm" : "h:mm AP")
            family: Theme.displayFont
            pixelSize: Theme.clock
            color: Theme.clockColor
        }

        PixelText {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "dd.MM")
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            root.hovered = true;
            Hint.show("календарь", root);
        }
        onExited: {
            root.hovered = false;
            Hint.hide();
        }
        onClicked: root.clicked()
    }
}
