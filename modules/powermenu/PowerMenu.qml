import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.powerMenuScreen === root.screenName
    panelWidth: 340
    // The list is five rows and a hint: let the plate fit them instead of
    // carrying 40px of empty water at the bottom.
    autoHeight: true
    panelNamespace: "quickshell:mew-powermenu"
    onCloseRequested: {
        root.confirmAction = "";
        Panels.closeAll();
    }

    property string confirmAction: ""
    // Keyboard cursor; -1 means the pointer owns the list.
    property int focusIndex: -1

    readonly property var actions: [
        {
            id: "lock",
            label: "заблокировать",
            icon: "lock",
            dangerous: false,
            command: ["qs", "ipc", "call", "lock", "lock"]
        },
        {
            id: "sleep",
            label: "сон",
            icon: "moon",
            dangerous: false,
            command: ["systemctl", "suspend"]
        },
        {
            id: "logout",
            label: "выйти",
            icon: "logout",
            dangerous: true,
            command: Compositor.quitCommand
        },
        {
            id: "reboot",
            label: "перезагрузка",
            icon: "restart",
            dangerous: true,
            command: ["systemctl", "reboot"]
        },
        {
            id: "shutdown",
            label: "выключить",
            icon: "power",
            dangerous: true,
            command: ["systemctl", "poweroff"]
        }
    ]

    function runAction(action): void {
        if (action.dangerous && root.confirmAction !== action.id) {
            root.confirmAction = action.id;
            return;
        }
        root.confirmAction = "";
        Panels.closeAll();
        Quickshell.execDetached(action.command);
    }

    function moveFocus(delta: int): void {
        const count = root.actions.length;
        if (count === 0)
            return;
        const from = root.focusIndex < 0 ? 0 : root.focusIndex;
        root.focusIndex = (from + delta + count) % count;
    }

    function activateFocused(): void {
        const action = root.actions[root.focusIndex];
        if (action)
            root.runAction(action);
    }

    onOpenChanged: {
        root.focusIndex = -1;
        if (root.open) {
            root.confirmAction = "";
            focusTimer.restart();
        }
    }

    Timer {
        id: focusTimer

        interval: 40
        onTriggered: keyCatcher.forceActiveFocus()
    }

    Item {
        id: keyCatcher

        anchors.fill: parent
        focus: true
        Keys.onUpPressed: root.moveFocus(-1)
        Keys.onDownPressed: root.moveFocus(1)
        Keys.onReturnPressed: root.activateFocused()
        Keys.onEnterPressed: root.activateFocused()
        Keys.onEscapePressed: {
            root.confirmAction = "";
            Panels.closeAll();
        }
    }

    Column {
        id: page

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.s2

        PanelTitle {
            id: header

            width: parent.width
            title: "питание"
            icon: "power"
            meta: root.confirmAction === "" ? "" : "ещё раз"
        }

        Column {
            id: actionsColumn

            width: parent.width
            spacing: 0

            Repeater {
                model: root.actions

                PanelRow {
                    required property var modelData
                    required property int index

                    width: actionsColumn.width
                    rowHeight: Theme.rowHLoose
                    label: modelData.label
                    icon: modelData.icon
                    danger: modelData.dangerous && root.confirmAction === modelData.id
                    marked: root.confirmAction === modelData.id
                    focused: root.focusIndex === index
                    value: modelData.dangerous && root.confirmAction === modelData.id ? "?" : ""
                    onClicked: root.runAction(modelData)
                    onHoveredChanged: if (hovered) root.focusIndex = index
                }
            }
        }

        PixelText {
            width: parent.width
            text: root.confirmAction === ""
                ? "выбери действие"
                : "нажми ещё раз, чтобы подтвердить"
            pixelSize: Theme.micro
            color: root.confirmAction === "" ? Theme.muted : Theme.alert
        }

        PanelFooter {
            width: parent.width
            hints: [
                { keys: "↑↓", label: "выбрать" },
                { keys: "enter", label: "подтвердить" },
                { keys: "esc", label: "закрыть" }
            ]
        }
    }
}
