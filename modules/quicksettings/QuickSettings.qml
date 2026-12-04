import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.quickSettingsScreen === root.screenName
    panelWidth: 420
    panelHeight: 470
    panelNamespace: "quickshell:mew-quicksettings"
    onCloseRequested: Panels.closeAll()

    function toggleTheme(): void {
        Settings.themeMode = Settings.themeMode === "day" ? "night" : "day";
    }

    Column {
        anchors.fill: parent
        spacing: 12

        Row {
            width: parent.width
            spacing: 10

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "gear"
                color: Theme.p.aqua
                accent: Theme.p.pink
                pixelSize: 2
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "быстрые настройки"
                family: Theme.displayFont
                pixelSize: Theme.textLarge
                color: Theme.p.text
            }
        }

        PixelPanel {
            width: parent.width
            height: 74
            notch: 4
            borderWidth: 2
            padding: 10
            showShadow: false
            fillColor: Theme.p.deepest
            borderColor: Theme.p.outline

            Row {
                anchors.fill: parent
                spacing: 10

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 130
                    spacing: 4

                    PixelText {
                        text: "mew.aqua"
                        pixelSize: 12
                        bold: true
                        color: Theme.p.text
                    }

                    PixelText {
                        text: Network.online ? "сеть на связи" : "сеть не найдена"
                        pixelSize: 10
                        color: Theme.p.muted
                    }

                    PixelText {
                        text: "аккумулятор: " + (Battery.present
                            ? Math.round(Battery.percent * 100) + "%"
                            : "нет")
                        pixelSize: 10
                        color: Theme.p.muted
                    }
                }

                PixelButton {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 52
                    height: 28
                    text: "пит"
                    onClicked: {
                        Panels.closeAll();
                        Panels.togglePowerMenu(root.screenName);
                    }
                }

                PixelButton {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 52
                    height: 28
                    text: "lock"
                    onClicked: Quickshell.execDetached(["qs", "ipc", "call", "lock", "lock"])
                }
            }
        }

        PixelSlider {
            width: parent.width
            label: "громкость"
            icon: "volume"
            color: Audio.effectiveMuted ? Theme.p.disabled : Theme.p.aqua
            value: Audio.volume
            onMoved: value => Audio.setVolume(value)
        }

        PixelSlider {
            width: parent.width
            visible: Brightness.available
            label: "яркость"
            icon: "sun"
            color: Theme.p.orange
            value: Brightness.percent / 100
            onMoved: value => Brightness.setPercent(value * 100)
        }

        Grid {
            width: parent.width
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: [
                    {
                        label: "wifi",
                        icon: "wifi",
                        active: Network.wifiEnabled,
                        detail: Network.online ? "вкл" : "выкл",
                        action: () => Network.setWifiEnabled(!Network.wifiEnabled)
                    },
                    {
                        label: "ночной свет",
                        icon: "moon",
                        active: NightLight.enabled,
                        detail: NightLight.enabled ? "вкл" : "выкл",
                        action: () => NightLight.toggle()
                    },
                    {
                        label: "микрофон",
                        icon: "mic",
                        active: !Audio.micMuted,
                        detail: Audio.micMuted ? "выкл" : "вкл",
                        action: () => Audio.toggleMicMute()
                    },
                    {
                        label: "не беспокоить",
                        icon: "bell",
                        active: Settings.dnd,
                        detail: Settings.dnd ? "вкл" : "выкл",
                        action: () => { Settings.dnd = !Settings.dnd; }
                    },
                    {
                        label: "тема",
                        icon: "sun",
                        active: Settings.themeMode === "day",
                        detail: Settings.themeMode === "day" ? "день" : "ночь",
                        action: () => root.toggleTheme()
                    },
                    {
                        label: "анимации",
                        icon: "fish",
                        active: Settings.motion,
                        detail: Settings.motion ? "вкл" : "выкл",
                        action: () => { Settings.motion = !Settings.motion; }
                    }
                ]

                Item {
                    id: tile

                    required property var modelData

                    width: Math.floor((parent.width - 8) / 2)
                    height: 52
                    property bool hovered: false

                    PixelPanel {
                        anchors.fill: parent
                        notch: 4
                        borderWidth: 2
                        padding: 0
                        showShadow: false
                        showHighlight: tile.modelData.active
                        fillColor: tile.modelData.active ? Theme.p.raised : Theme.p.deepest
                        borderColor: tile.modelData.active ? Theme.p.aqua
                            : tile.hovered ? Theme.p.outline
                            : Theme.p.outline
                    }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        PixelIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: tile.modelData.icon
                            color: tile.modelData.active ? Theme.p.aqua : Theme.p.disabled
                            accent: tile.modelData.active ? Theme.cool : Theme.p.disabled
                            pixelSize: 2
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 34
                            spacing: 2

                            PixelText {
                                width: parent.width
                                text: tile.modelData.label
                                pixelSize: 10
                                bold: tile.modelData.active
                                color: Theme.p.text
                                elide: Text.ElideRight
                            }

                            PixelText {
                                width: parent.width
                                text: tile.modelData.detail
                                pixelSize: 10
                                color: Theme.p.muted
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: tile.hovered = true
                        onExited: tile.hovered = false
                        onClicked: tile.modelData.action()
                    }
                }
            }
        }

        Row {
            width: parent.width
            spacing: 8

            PixelButton {
                width: Math.floor((parent.width - 8) / 2)
                text: "настройки"
                onClicked: {
                    Panels.closeAll();
                    Panels.toggleSettings(root.screenName);
                }
            }

            PixelButton {
                width: Math.floor((parent.width - 8) / 2)
                text: "питание"
                onClicked: {
                    Panels.closeAll();
                    Panels.togglePowerMenu(root.screenName);
                }
            }
        }
    }
}
