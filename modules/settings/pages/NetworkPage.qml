import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"

// Network: the NetworkManager state the bar fish swims on top of.
Column {
    id: root

    width: parent ? parent.width : implicitWidth
    spacing: Theme.s3

    SettingsCard {
        width: root.width
        title: "wi-fi"

        Column {
            width: parent.width

            SettingRow {
                width: parent.width
                label: "беспроводная сеть"
                icon: "wifi"
                value: Network.wifiEnabled ? "вкл" : "выкл"
                checked: Network.wifiEnabled
                onToggled: Network.setWifiEnabled(!Network.wifiEnabled)
            }

            InfoRow {
                width: parent.width
                label: "состояние"
                icon: Network.online ? "wifi" : "wifiOff"
                value: Network.online ? "подключено" : "нет сети"
            }

            CardNote {
                width: parent.width
                text: "список сетей и пароли — в nmtui: оболочка не хранит ключи"
            }
        }
    }

    SettingsCard {
        width: root.width
        title: "устройства"

        Column {
            width: parent.width

            Repeater {
                model: Network.devices

                delegate: InfoRow {
                    required property var modelData

                    width: parent.width
                    label: modelData.name ?? "устройство"
                    value: modelData.connected ? "подключено" : "—"
                    icon: modelData.connected ? "check" : ""
                }
            }

            CardNote {
                width: parent.width
                visible: Network.devices.length === 0
                text: "NetworkManager не отдал ни одного устройства"
            }
        }
    }
}
