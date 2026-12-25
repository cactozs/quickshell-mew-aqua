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

    // Keyboard cursor in the list: arrows move it, Delete drops the selected
    // notification, Enter runs its first action, D toggles do-not-disturb.
    property int selectedIndex: -1

    function moveSelection(delta: int): void {
        const count = Notifs.list.length;
        if (count === 0) {
            root.selectedIndex = -1;
            return;
        }
        root.selectedIndex = root.selectedIndex < 0
            ? (delta > 0 ? 0 : count - 1)
            : (root.selectedIndex + delta + count) % count;
        list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    function dismissSelected(): void {
        const item = Notifs.list[root.selectedIndex];
        if (!item)
            return;
        const next = Math.min(root.selectedIndex, Notifs.list.length - 2);
        Notifs.dismiss(item);
        root.selectedIndex = Notifs.list.length === 0 ? -1 : Math.max(0, next);
    }

    function acceptSelected(): void {
        const item = Notifs.list[root.selectedIndex];
        if (!item)
            return;
        const actions = item.actions ?? [];
        if (actions.length === 0)
            return;
        if (typeof actions[0].invoke === "function")
            actions[0].invoke();
        Notifs.dismiss(item);
    }

    onOpenChanged: {
        if (!root.open) {
            root.confirmClear = false;
            root.selectedIndex = -1;
            return;
        }
        keyTimer.restart();
    }

    Timer {
        id: keyTimer

        interval: 40
        onTriggered: keyCatcher.forceActiveFocus()
    }

    Item {
        id: keyCatcher

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Panels.closeAll()
        Keys.onUpPressed: root.moveSelection(-1)
        Keys.onDownPressed: root.moveSelection(1)
        Keys.onDeletePressed: root.dismissSelected()
        Keys.onReturnPressed: root.acceptSelected()
        Keys.onEnterPressed: root.acceptSelected()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace) {
                root.dismissSelected();
                event.accepted = true;
            } else if (event.text.toLowerCase() === "d") {
                Settings.dnd = !Settings.dnd;
                event.accepted = true;
            } else if (event.text.toLowerCase() === "c") {
                root.clearOrAsk();
                event.accepted = true;
            }
        }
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
        anchors.bottom: keyHints.top
        anchors.bottomMargin: Theme.s2
        clip: true
        model: Notifs.list
        boundsBehavior: Flickable.StopAtBounds

        delegate: NotifRow {
            required property var modelData
            required property int index

            width: list.width
            notification: modelData
            last: index === list.count - 1
            selected: index === root.selectedIndex
            onDismissed: Notifs.dismiss(modelData)
            onHoveredChanged: if (hovered) root.selectedIndex = index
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

    // Six bindings are too many for one line in a 420px plate: split them in
    // two so nothing wraps or clips.
    Column {
        id: keyHints

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: Theme.s1

        PanelFooter {
            width: parent.width
            hints: [
                { keys: "↑↓", label: "выбрать" },
                { keys: "enter", label: "действие" },
                { keys: "del", label: "убрать" }
            ]
        }

        PanelFooter {
            width: parent.width
            hints: [
                { keys: "d", label: "днд" },
                { keys: "c", label: "очистить" },
                { keys: "esc", label: "закрыть" }
            ]
        }
    }
}

