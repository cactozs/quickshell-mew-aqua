import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"

// Sound: the same wpctl state the bar and the volume keys use, so a change
// here is a change everywhere.
Column {
    id: root

    width: parent ? parent.width : implicitWidth
    spacing: Theme.s3

    SettingsCard {
        width: root.width
        title: "выход"

        Column {
            width: parent.width

            Item {
                width: parent.width
                height: 52

                PixelSlider {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.s2
                    anchors.rightMargin: Theme.s2
                    anchors.verticalCenter: parent.verticalCenter
                    label: "громкость"
                    icon: "volume"
                    color: Audio.effectiveMuted ? Theme.disabled : Theme.accent
                    value: Audio.volume
                    onMoved: value => Audio.setVolume(value)
                }
            }

            SettingRow {
                width: parent.width
                label: "выключить звук"
                icon: "volumeOff"
                value: Audio.muted ? "mute" : Audio.percent + "%"
                checked: Audio.muted
                onToggled: Audio.toggleMute()
            }

            Item {
                width: parent.width
                height: Theme.listRow

                Row {
                    x: Theme.s2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.s1

                    PixelButton {
                        width: 56
                        height: Theme.control
                        text: "0%"
                        onClicked: Audio.setVolume(0)
                    }

                    PixelButton {
                        width: 56
                        height: Theme.control
                        text: "50%"
                        onClicked: Audio.setVolume(0.5)
                    }

                    PixelButton {
                        width: 56
                        height: Theme.control
                        text: "100%"
                        onClicked: Audio.setVolume(1)
                    }
                }
            }
        }
    }

    SettingsCard {
        width: root.width
        title: "вход"

        Column {
            width: parent.width

            SettingRow {
                width: parent.width
                label: "микрофон"
                icon: "mic"
                value: Audio.micMuted ? "выкл" : "вкл"
                checked: !Audio.micMuted
                onToggled: Audio.toggleMicMute()
            }

            CardNote {
                width: parent.width
                text: "звук идёт через wpctl и слушается pactl, поэтому громкость "
                    + "с клавиш и отсюда — одно и то же значение"
            }
        }
    }
}
