import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"

// Notifications: do-not-disturb, the history size and the way back to the
// bell's centre.
Column {
    id: root

    width: parent ? parent.width : implicitWidth
    spacing: Theme.s3

    // Apps seen in the history plus any muted one (so it can be unmuted
    // before it writes another notification).
    readonly property var apps: {
        const counts = new Map();
        for (const n of Notifs.list) {
            const name = n.appName ?? "";
            if (name === "")
                continue;
            counts.set(name, (counts.get(name) ?? 0) + 1);
        }
        for (const name of Settings.mutedApps) {
            if (!counts.has(name))
                counts.set(name, 0);
        }
        return Array.from(counts, ([name, count]) => ({
            name: name,
            count: count,
            muted: Settings.appMuted(name)
        })).sort((a, b) => b.count - a.count || a.name.localeCompare(b.name));
    }

    SettingsCard {
        width: root.width
        title: "режим"

        Column {
            width: parent.width

            SettingRow {
                width: parent.width
                label: "не беспокоить"
                icon: "bellOff"
                value: Settings.dnd ? "тихо" : "вкл"
                checked: Settings.dnd
                onToggled: Settings.dnd = !Settings.dnd
            }

            CardNote {
                width: parent.width
                text: "в «не беспокоить» всплывашки не появляются, "
                    + "но уведомления всё равно попадают в центр"
            }
        }
    }

    SettingsCard {
        width: root.width
        title: "история"

        Column {
            width: parent.width

            PanelRow {
                width: parent.width
                label: "уведомлений в центре"
                icon: "bell"
                value: Notifs.unread + " шт."
                marked: Notifs.unread > 0
                onClicked: Panels.toggleNotifications(Panels.settingsScreen !== ""
                    ? Panels.settingsScreen : Compositor.focusedOutput)
            }

            PanelRow {
                width: parent.width
                label: "очистить историю"
                icon: "close"
                value: Notifs.unread > 0 ? "без возврата" : ""
                danger: Notifs.unread > 0
                onClicked: Notifs.clear()
            }

            CardNote {
                width: parent.width
                text: "история переживает перезапуск оболочки: она лежит в state/notifications.json"
            }
        }
    }

    SettingsCard {
        width: root.width
        title: "приложения"
        visible: root.apps.length > 0

        Column {
            width: parent.width

            Repeater {
                model: root.apps

                SettingRow {
                    required property var modelData

                    width: parent.width
                    label: modelData.name
                    icon: modelData.muted ? "bellOff" : "bell"
                    value: modelData.count > 0 ? modelData.count + " шт." : "тихо"
                    checked: !modelData.muted
                    onToggled: Settings.setAppMuted(modelData.name, !modelData.muted)
                }
            }

            CardNote {
                width: parent.width
                text: "выключенное приложение не показывает всплывашки, "
                    + "но его уведомления всё равно попадают в центр"
            }
        }
    }
}
