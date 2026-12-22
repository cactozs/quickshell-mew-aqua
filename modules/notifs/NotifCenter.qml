import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.notificationsScreen === root.screenName
    panelWidth: 420
    panelHeight: 480
    panelNamespace: "quickshell:mew-notifs"
    anchorSide: "right"
    onCloseRequested: Panels.closeAll()

    // Wiping the whole history takes a second press, same as the clipboard;
    // the ask expires on its own so a stray click cannot hang around.
    property bool confirmClear: false

    function clearOrAsk(): void {
        if (Notifs.list.length === 0)
            return;
        if (!root.confirmClear) {
            root.confirmClear = true;
            confirmTimer.restart();
            return;
        }
        root.confirmClear = false;
        confirmTimer.stop();
        Notifs.clear();
    }

    onOpenChanged: {
        if (!root.open)
            root.confirmClear = false;
    }

    Timer {
        id: confirmTimer
        interval: 3000
        onTriggered: root.confirmClear = false
    }

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "уведомления"
        icon: "bell"
        meta: root.confirmClear ? "ещё раз"
            : Notifs.unread > 0 ? String(Notifs.unread) : ""
    }

    Row {
        id: actions

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.s2
        spacing: Theme.s2

        PixelButton {
            width: Theme.cellWidth(actions.width, 2, Theme.s2)
            text: Settings.dnd ? "днд: вкл" : "днд: выкл"
            active: Settings.dnd
            onClicked: Settings.dnd = !Settings.dnd
        }

        PixelButton {
            width: Theme.cellWidth(actions.width, 2, Theme.s2)
            text: root.confirmClear ? "точно?" : "очистить"
            active: root.confirmClear
            enabled: Notifs.list.length > 0
            onClicked: root.clearOrAsk()
        }
    }

    Rule {
        id: actionRule

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: actions.bottom
        anchors.topMargin: Theme.s2
    }

    ListView {
        id: list

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: actionRule.bottom
        anchors.bottom: parent.bottom
        clip: true
        model: Notifs.list
        boundsBehavior: Flickable.StopAtBounds

        delegate: NotifRow {
            required property var modelData
            required property int index

            width: list.width
            notification: modelData
            last: index === list.count - 1
            onDismissed: Notifs.dismiss(modelData)
        }

        EmptyState {
            anchors.centerIn: parent
            visible: Notifs.list.length === 0
            icon: "bell"
            title: "тихо"
            hint: "кот спит, ничего не пришло"
        }
    }

    Item {
        anchors.right: parent.right
        anchors.rightMargin: -Theme.s1
        anchors.top: list.top
        anchors.bottom: list.bottom
        width: Theme.border

        PixelScrollBar {
            anchors.left: parent.left
            anchors.right: parent.right
            flickable: list
        }
    }
}

