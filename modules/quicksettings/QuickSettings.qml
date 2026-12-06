import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.quickSettingsScreen === root.screenName
    panelWidth: 400
    panelHeight: 400
    panelNamespace: "quickshell:mew-quicksettings"
    // Opens under the gear, not in the middle of the screen.
    anchorSide: "right"
    onCloseRequested: Panels.closeAll()

    function toggleTheme(): void {
        Settings.themeMode = Settings.themeMode === "day" ? "night" : "day";
    }

    readonly property var toggles: [
        {
            label: "wifi",
            icon: "wifi",
            active: Network.wifiEnabled,
            action: () => Network.setWifiEnabled(!Network.wifiEnabled)
        },
        {
            label: "ночной свет",
            icon: "moon",
            active: NightLight.enabled,
            action: () => NightLight.toggle()
        },
        {
            label: "микрофон",
            icon: "mic",
            active: !Audio.micMuted,
            action: () => Audio.toggleMicMute()
        },
        {
            label: "не беспокоить",
            icon: "bellOff",
            active: Settings.dnd,
            action: () => { Settings.dnd = !Settings.dnd; }
        },
        {
            label: "кафеин",
            icon: "coffee",
            active: Caffeine.enabled,
            action: () => Caffeine.toggle()
        },
        {
            label: "дневная тема",
            icon: "sun",
            active: Settings.themeMode === "day",
            action: () => root.toggleTheme()
        },
        {
            label: "анимации",
            icon: "bubble",
            active: Settings.motion,
            action: () => { Settings.motion = !Settings.motion; }
        }
    ]

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "быстрые настройки"
        icon: "bubble"
    }

    Column {
        id: controls

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.s2
        spacing: Theme.s2

        PixelSlider {
            width: parent.width
            label: "громкость"
            icon: "volume"
            color: Audio.effectiveMuted ? Theme.disabled : Theme.accent
            value: Audio.volume
            onMoved: value => Audio.setVolume(value)
        }

        PixelSlider {
            width: parent.width
            visible: Brightness.available
            label: "яркость"
            icon: "sun"
            color: Theme.signal
            value: Brightness.percent / 100
            onMoved: value => Brightness.setPercent(value * 100)
        }

        Rule {
            width: parent.width
        }

        Grid {
            width: parent.width
            columns: 2
            columnSpacing: Theme.s2
            rowSpacing: Theme.s1

            Repeater {
                model: root.toggles

                SettingRow {
                    required property var modelData

                    width: Theme.cellWidth(controls.width, 2, Theme.s2)
                    label: modelData.label
                    icon: modelData.icon
                    checked: modelData.active
                    onToggled: modelData.action()
                }
            }
        }

        Rule {
            width: parent.width
        }
    }

    PixelText {
        id: status

        anchors.left: parent.left
        anchors.bottom: footer.top
        anchors.bottomMargin: Theme.s2
        text: "mew.aqua · " + (Network.online ? "сеть" : "нет сети")
            + (Battery.present ? " · " + Math.round(Battery.percent * 100) + "%" : "")
        family: Theme.monoFont
        pixelSize: Theme.micro
        color: Theme.muted
    }

    Row {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: Theme.s2

        PixelButton {
            width: Theme.cellWidth(footer.width, 2, Theme.s2)
            text: "настройки"
            onClicked: {
                Panels.closeAll();
                Panels.toggleSettings(root.screenName);
            }
        }

        PixelButton {
            width: Theme.cellWidth(footer.width, 2, Theme.s2)
            text: "питание"
            onClicked: {
                Panels.closeAll();
                Panels.togglePowerMenu(root.screenName);
            }
        }
    }
}
