import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Status readouts are bare. Only volume is a control, so only it grows a
// hover fill. Numbers are mono, the rest is quiet.
Row {
    id: root

    spacing: Theme.s3

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Caffeine.enabled
        name: "coffee"
        color: Theme.signal
        accent: Theme.signal
        pixelSize: 2
    }

    PixelIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: Network.online ? "wifi" : "wifiOff"
        color: Network.online ? Theme.accent : Theme.disabled
        accent: Network.online ? Theme.accent : Theme.disabled
        pixelSize: 2
    }

    Item {
        id: volume

        anchors.verticalCenter: parent.verticalCenter
        width: Theme.control
        height: Theme.control

        property bool hovered: false

        Rectangle {
            anchors.fill: parent
            color: volume.hovered ? Theme.raised : "transparent"

            Behavior on color {
                enabled: Theme.motion
                ColorAnimation { duration: Theme.animFast }
            }
        }

        PixelIcon {
            anchors.centerIn: parent
            name: Audio.effectiveMuted ? "volumeOff" : "volume"
            color: Audio.effectiveMuted ? Theme.disabled : Theme.text
            accent: Audio.effectiveMuted ? Theme.disabled : Theme.accent
            pixelSize: 2
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: volume.hovered = true
            onExited: volume.hovered = false
            onClicked: Audio.toggleMute()
            onWheel: wheel => {
                Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05));
            }
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.s1
        visible: Battery.present

        PixelIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: "battery"
            color: Battery.charging ? Theme.accent
                : Battery.percent < 0.2 ? Theme.alert
                : Theme.muted
            accent: Battery.charging ? Theme.accent : Theme.muted
            pixelSize: 2
        }

        PixelText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Battery.percent * 100) + "%"
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.text
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.s2
        visible: SystemStats.ready

        MiniMeter {
            anchors.verticalCenter: parent.verticalCenter
            value: SystemStats.cpu
            color: Theme.accent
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
        visible: Compositor.currentLayout !== ""
        text: Compositor.currentLayout
        family: Theme.monoFont
        pixelSize: Theme.micro
        color: Theme.muted
    }
}
