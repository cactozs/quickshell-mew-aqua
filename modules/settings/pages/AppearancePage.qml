import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"

// Appearance: the shell's own look. Everything here is a stored preference,
// written straight into state/settings.json by services/Settings.qml.
Column {
    id: root

    width: parent ? parent.width : implicitWidth
    spacing: Theme.s3

    SettingsCard {
        width: root.width
        title: "тема"

        Column {
            width: parent.width

            SettingRow {
                width: parent.width
                label: "дневная тема"
                icon: "sun"
                value: Settings.themeMode === "day" ? "день" : "ночь"
                checked: Settings.themeMode === "day"
                onToggled: Settings.themeMode = Settings.themeMode === "day" ? "night" : "day"
            }

            SettingRow {
                width: parent.width
                label: "анимации"
                icon: "bubble"
                value: Settings.motion ? "вкл" : "выкл"
                checked: Settings.motion
                onToggled: Settings.motion = !Settings.motion
            }

            SettingRow {
                width: parent.width
                label: "окрашивать систему"
                icon: "drop"
                value: "gtk · qt · foot"
                checked: Settings.systemTheme
                onToggled: {
                    Settings.systemTheme = !Settings.systemTheme;
                    SystemTheme.applyAll();
                }
            }

            PanelRow {
                width: parent.width
                label: "перекрасить системные темы"
                icon: "restart"
                value: "сейчас"
                onClicked: SystemTheme.applyAll()
            }

            CardNote {
                width: parent.width
                text: "палитру считает matugen из обоев; дневная и ночная темы красят "
                    + "niri, foot, gtk, qt и bat вместе"
            }
        }
    }

    SettingsCard {
        width: root.width
        title: "иконки"
        note: "иконки рисуются с нуля или перерисовываются в пиксели из настоящих"

        Column {
            width: parent.width

            SettingRow {
                width: parent.width
                label: "пиксельные иконки"
                icon: "icons"
                value: PixelIcons.busy
                    ? PixelIcons.done + "/" + PixelIcons.total
                    : Object.keys(PixelIcons.icons).length + " готово"
                checked: Settings.pixelIcons
                onToggled: {
                    Settings.pixelIcons = !Settings.pixelIcons;
                    if (Settings.pixelIcons && Object.keys(PixelIcons.icons).length === 0)
                        PixelIcons.start();
                }
            }

            PanelRow {
                width: parent.width
                label: PixelIcons.busy ? "перерисовать иконки" : "сделать иконки пиксельными"
                icon: "icons"
                value: PixelIcons.error !== "" ? PixelIcons.error
                    : PixelIcons.busy ? PixelIcons.done + "/" + PixelIcons.total : ""
                danger: PixelIcons.error !== ""
                onClicked: PixelIcons.start()
            }

            SettingRow {
                width: parent.width
                label: "иконки от нейросети"
                icon: "image"
                value: IconGen.busy
                    ? IconGen.done + "/" + IconGen.total
                    : Object.keys(IconGen.icons).length + " готово"
                checked: Settings.aiIcons
                onToggled: Settings.aiIcons = !Settings.aiIcons
            }

            PanelRow {
                width: parent.width
                label: IconGen.busy ? "остановить генерацию" : "сгенерировать иконки"
                icon: "image"
                value: IconGen.error !== "" ? IconGen.error
                    : IconGen.busy ? IconGen.done + "/" + IconGen.total : ""
                danger: IconGen.error !== ""
                onClicked: IconGen.start()
            }

            CardNote {
                width: parent.width
                text: "нужен NVIDIA_API_KEY в окружении; иконки кэшируются в state/ai-icons"
                color: IconGen.apiKey === "" ? Theme.alert : Theme.disabled
            }
        }
    }
}
