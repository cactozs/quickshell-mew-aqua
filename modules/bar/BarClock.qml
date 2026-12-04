import QtQuick
import Quickshell
import "../../components"
import "../../theme"

Item {
    id: root

    signal clicked()

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 6

        PixelText {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            family: Theme.displayFont
            pixelSize: Theme.textClock
            color: Theme.clockColor
            shadow: !Theme.light
            shadowColor: Theme.p.ink
            shadowOffset: 2
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            PixelIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "calendar"
                color: Theme.light ? Theme.p.text : Theme.p.lemon
                accent: Theme.p.orange
                pixelSize: 2
            }

            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "dd.MM")
                pixelSize: Theme.textSmall
                color: Theme.p.muted
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
