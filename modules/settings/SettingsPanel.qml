import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.settingsScreen === root.screenName
    panelWidth: 460
    panelHeight: 520
    panelNamespace: "quickshell:mew-settings"
    onCloseRequested: Panels.closeAll()

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col

            width: parent.width
            spacing: 10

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
                    text: "настройки"
                    family: Theme.displayFont
                    pixelSize: Theme.textLarge
                    color: Theme.p.text
                }
            }

            PixelText { text: "оболочка"; pixelSize: 10; color: Theme.p.muted }

            PixelToggle {
                width: parent.width
                checked: Settings.themeMode === "day"
                label: "дневная тема"
                detail: "переключает палитру оболочки"
                onToggled: Settings.themeMode = Settings.themeMode === "day" ? "night" : "day"
            }

            PixelToggle {
                width: parent.width
                checked: Settings.motion
                label: "анимации"
                detail: "пузырьки, рыбы и дыхание кота"
                onToggled: Settings.motion = !Settings.motion
            }

            PixelToggle {
                width: parent.width
                checked: Settings.pixelIcons
                label: "пиксельные иконки"
                detail: "строгое пиксельное масштабирование"
                onToggled: Settings.pixelIcons = !Settings.pixelIcons
            }

            PixelToggle {
                width: parent.width
                checked: Settings.dnd
                label: "не беспокоить"
                detail: "скрывать всплывающие уведомления"
                onToggled: Settings.dnd = !Settings.dnd
            }

            PixelToggle {
                width: parent.width
                checked: Settings.wallpaper
                label: "аквариумные обои"
                detail: "живой фон (M4)"
                onToggled: Settings.wallpaper = !Settings.wallpaper
            }

            PixelText { text: "системная тема"; pixelSize: 10; color: Theme.p.muted }

            PixelToggle {
                width: parent.width
                checked: Settings.systemTheme
                label: "применять system theme"
                detail: "gtk/qt/niri/foot/nvim/zed/fish/bat"
                onToggled: {
                    Settings.systemTheme = !Settings.systemTheme;
                    SystemTheme.applyAll();
                }
            }

            PixelToggle {
                width: parent.width
                checked: Settings.systemThemeMode === "day"
                label: "дневная system theme"
                detail: "независимо от темы оболочки"
                onToggled: {
                    Settings.systemThemeMode = Settings.systemThemeMode === "day" ? "night" : "day";
                    SystemTheme.applyAll();
                }
            }

            PixelText { text: "блокировка"; pixelSize: 10; color: Theme.p.muted }

            PixelToggle {
                width: parent.width
                checked: Settings.lockEnabled
                label: "блокировка экрана"
                detail: "idle 5 мин, мониторы 7.5 мин"
                onToggled: Settings.lockEnabled = !Settings.lockEnabled
            }

            PixelText {
                width: parent.width
                text: "lock timeout: " + Settings.lockTimeout + "с, monitor off: " + Settings.monitorOffTimeout + "с"
                pixelSize: 10
                color: Theme.p.muted
            }

            PixelButton {
                width: parent.width
                text: "применить system theme"
                onClicked: SystemTheme.applyAll()
            }
        }
    }
}
