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
                checked: Settings.themeMode === "day"
                onToggled: Settings.themeMode = Settings.themeMode === "day" ? "night" : "day"
            }

            SettingRow {
                width: col.width
                label: "анимации"
                checked: Settings.motion
                onToggled: Settings.motion = !Settings.motion
            }

            SettingRow {
                width: col.width
                label: "пиксельные иконки"
                checked: Settings.pixelIcons
                onToggled: Settings.pixelIcons = !Settings.pixelIcons
            }

            SettingRow {
                width: col.width
                label: "не беспокоить"
                checked: Settings.dnd
                onToggled: Settings.dnd = !Settings.dnd
            }

            PanelRow {
                width: col.width
                label: "обои"
                value: Wallpaper.currentName !== "" ? Wallpaper.currentName : "не выбраны"
                onClicked: Panels.toggleWallpaper(root.screenName)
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
                value: "gtk · qt · niri"
                checked: Settings.systemTheme
                onToggled: {
                    Settings.systemTheme = !Settings.systemTheme;
                    SystemTheme.applyAll();
                }
            }

            SettingRow {
                width: col.width
                label: "дневная system theme"
                checked: Settings.systemThemeMode === "day"
                onToggled: {
                    Settings.systemThemeMode = Settings.systemThemeMode === "day" ? "night" : "day";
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
                checked: Settings.lockEnabled
                onToggled: Settings.lockEnabled = !Settings.lockEnabled
            }

            PixelText {
                width: col.width
                text: "лок " + Settings.lockTimeout + " с · экран гаснет "
                    + Settings.monitorOffTimeout + " с"
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.muted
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

    Rectangle {
        id: scrollbar

        anchors.right: parent.right
        anchors.rightMargin: -Theme.s1
        anchors.top: view.top
        width: Theme.border
        height: Math.max(24, view.height * (view.height / Math.max(view.height, view.contentHeight)))
        y: view.contentY < 0 ? 0 : Math.min(view.height - height,
            view.contentY / Math.max(1, view.contentHeight - view.height) * (view.height - height))
        color: Theme.line
        visible: view.contentHeight > view.height
    }
}
