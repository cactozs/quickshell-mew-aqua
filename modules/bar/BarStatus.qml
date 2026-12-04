import QtQuick
import "../../components"
import "../../services"
import "../../theme"

Row {
    id: root

    spacing: 10

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: "wifi"
        color: Network.online ? Theme.p.aqua : Theme.p.disabled
        accent: Network.online ? Theme.cool : Theme.p.disabled
        highlight: Theme.cool
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16

        PixelIcon {
            anchors.centerIn: parent
            name: "volume"
            color: Audio.effectiveMuted ? Theme.p.disabled : Theme.cool
            accent: Audio.effectiveMuted ? Theme.p.disabled : Theme.p.aqua
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Audio.toggleMute()
            onWheel: wheel => {
                Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05));
            }
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        visible: Battery.present

        PixelIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: "battery"
            color: Battery.charging ? Theme.cool
                : Battery.percent < 0.2 ? Theme.p.coral
                : Theme.p.aqua
            accent: Battery.charging ? Theme.cool : Theme.p.aqua
        }

        PixelText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Battery.percent * 100) + "%"
            pixelSize: 10
            color: Theme.p.muted
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        visible: SystemStats.ready

        MiniMeter {
            anchors.verticalCenter: parent.verticalCenter
            value: SystemStats.cpu
            color: Theme.p.aqua
            icon: "cpu"
        }

        MiniMeter {
            anchors.verticalCenter: parent.verticalCenter
            value: SystemStats.ram
            color: Theme.cool
            icon: "ram"
        }
    }

    PixelText {
        anchors.verticalCenter: parent.verticalCenter
        visible: Niri.currentLayout !== ""
        text: Niri.currentLayout.toUpperCase()
        pixelSize: 10
        color: Theme.p.muted
    }
}
