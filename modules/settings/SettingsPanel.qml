import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.settingsScreen === root.screenName
    panelWidth: 440
    panelHeight: 500
    panelNamespace: "quickshell:mew-settings"
    onCloseRequested: Panels.closeAll()

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "настройки"
        icon: "gear"
    }

    Flickable {
        id: view

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: Theme.s2
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col

            width: view.width
            spacing: 2

            PixelText {
                height: 24
                text: "оболочка"
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.muted
                verticalAlignment: Text.AlignBottom
            }

            SettingRow {
                width: col.width
                label: "дневная тема"
                icon: "sun"
                checked: Settings.themeMode === "day"
                onToggled: Settings.themeMode = Settings.themeMode === "day" ? "night" : "day"
            }

            SettingRow {
                width: col.width
                label: "анимации"
                icon: "bubble"
                checked: Settings.motion
                onToggled: Settings.motion = !Settings.motion
            }

            SettingRow {
                width: col.width
                label: "пиксельные иконки"
                icon: "icons"
                value: PixelIcons.busy
                    ? PixelIcons.done + "/" + PixelIcons.total
                    : (Object.keys(PixelIcons.icons).length + " готово")
                checked: Settings.pixelIcons
                onToggled: {
                    Settings.pixelIcons = !Settings.pixelIcons;
                    if (Settings.pixelIcons && Object.keys(PixelIcons.icons).length === 0)
                        PixelIcons.start();
                }
            }

            PanelRow {
                width: col.width
                label: "сделать иконки пиксельными"
                icon: "icons"
                value: PixelIcons.error !== "" ? PixelIcons.error : ""
                danger: PixelIcons.error !== ""
                onClicked: PixelIcons.start()
            }

            SettingRow {
                width: col.width
                label: "иконки от нейросети"
                icon: "image"
                value: IconGen.busy
                    ? IconGen.done + "/" + IconGen.total
                    : (Object.keys(IconGen.icons).length + " готово")
                checked: Settings.aiIcons
                onToggled: Settings.aiIcons = !Settings.aiIcons
            }

            PanelRow {
                width: col.width
                label: IconGen.busy ? "остановить генерацию" : "сгенерировать иконки"
                icon: "image"
                value: IconGen.error !== "" ? IconGen.error : IconGen.busy ? "стой" : ""
                danger: IconGen.error !== ""
                onClicked: IconGen.start()
            }

            SettingRow {
                width: col.width
                label: "не беспокоить"
                icon: "bellOff"
                checked: Settings.dnd
                onToggled: Settings.dnd = !Settings.dnd
            }

            PanelRow {
                width: col.width
                label: "обои · ночь"
                icon: "image"
                value: Wallpaper.nameFor("night") !== "" ? Wallpaper.nameFor("night") : "не выбраны"
                onClicked: Panels.toggleWallpaper(root.screenName, "night")
            }

            PanelRow {
                width: col.width
                label: "обои · день"
                icon: "image"
                value: Wallpaper.nameFor("day") !== "" ? Wallpaper.nameFor("day") : "не выбраны"
                onClicked: Panels.toggleWallpaper(root.screenName, "day")
            }

            Rule {
                width: col.width
            }

            PixelText {
                height: 24
                text: "системная тема"
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.muted
                verticalAlignment: Text.AlignBottom
            }

            SettingRow {
                width: col.width
                label: "применять system theme"
                icon: "sun"
                value: (Settings.themeMode === "day" ? "светлая" : "тёмная") + " · gtk · qt · foot"
                checked: Settings.systemTheme
                onToggled: {
                    Settings.systemTheme = !Settings.systemTheme;
                    SystemTheme.applyAll();
                }
            }

            Rule {
                width: col.width
            }

            PixelText {
                height: 24
                text: "блокировка"
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.muted
                verticalAlignment: Text.AlignBottom
            }

            SettingRow {
                width: col.width
                label: "блокировка экрана"
                icon: "lock"
                checked: Settings.lockEnabled
                onToggled: Settings.lockEnabled = !Settings.lockEnabled
            }

            SettingRow {
                width: col.width
                label: "кафеин"
                icon: "coffee"
                value: Caffeine.active ? "вкл" : Caffeine.enabled ? "пауза" : ""
                checked: Caffeine.enabled
                onToggled: Caffeine.toggle()
            }

            StepperRow {
                width: col.width
                label: "лок через"
                value: Settings.lockTimeout + " с"
                onMinus: Settings.lockTimeout = Math.max(30, Settings.lockTimeout - 30)
                onPlus: Settings.lockTimeout = Math.min(3600, Settings.lockTimeout + 30)
            }

            StepperRow {
                width: col.width
                label: "экран гаснет"
                value: Settings.monitorOffTimeout + " с"
                onMinus: Settings.monitorOffTimeout = Math.max(60, Settings.monitorOffTimeout - 60)
                onPlus: Settings.monitorOffTimeout = Math.min(7200, Settings.monitorOffTimeout + 60)
            }

            Item {
                width: 1
                height: Theme.s1
            }

            PixelButton {
                width: col.width
                text: "обновить темы"
                onClicked: SystemTheme.applyAll()
            }
        }
    }

    Item {
        id: scrollTrack

        anchors.right: parent.right
        anchors.rightMargin: -Theme.s1
        anchors.top: view.top
        width: Theme.border
        height: view.height

        PixelScrollBar {
            anchors.left: parent.left
            anchors.right: parent.right
            flickable: view
        }
    }
}
