import Quickshell
pragma ComponentBehavior: Bound
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.powerMenuScreen === root.screenName
    panelWidth: 340
    // The plate carries a header, two rows of tiles and a hint: let it fit
    // them instead of padding the water at the bottom.
    autoHeight: true
    panelNamespace: "quickshell:mew-powermenu"
    onCloseRequested: {
        root.confirmAction = "";
        Panels.closeAll();
    }

    property string confirmAction: ""
    // Keyboard cursor; -1 means the pointer owns the grid.
    property int focusIndex: -1

    readonly property int columns: 3

    readonly property var actions: [
        {
            id: "lock",
            label: "блокировка",
            icon: "pwLock",
            dangerous: false,
            command: ["qs", "ipc", "call", "lock", "lock"]
        },
        {
            id: "sleep",
            label: "сон",
            icon: "pwSleep",
            dangerous: false,
            command: ["systemctl", "suspend"]
        },
        {
            id: "logout",
            label: "выйти",
            icon: "pwLogout",
            dangerous: true,
            command: Compositor.quitCommand
        },
        {
            id: "reboot",
            label: "перезагрузка",
            icon: "pwReboot",
            dangerous: true,
            command: ["systemctl", "reboot"]
        },
        {
            id: "shutdown",
            label: "выключить",
            icon: "pwShutdown",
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

    // Grid navigation: columns stay put, rows clamp at the edges. The last
    // row is short, so landing past its end falls back to the last tile.
    function moveFocus(dx: int, dy: int): void {
        const count = root.actions.length;
        if (count === 0)
            return;
        if (root.focusIndex < 0) {
            root.focusIndex = 0;
            return;
        }
        const rowCount = Math.ceil(count / root.columns);
        const col = Math.min(root.focusIndex % root.columns + dx, root.columns - 1);
        const row = Math.max(0, Math.min(Math.floor(root.focusIndex / root.columns) + dy, rowCount - 1));
        const next = row * root.columns + Math.min(col, root.columns - 1);
        root.focusIndex = Math.min(next, count - 1);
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
        Keys.onUpPressed: root.moveFocus(0, -1)
        Keys.onDownPressed: root.moveFocus(0, 1)
        Keys.onLeftPressed: root.moveFocus(-1, 0)
        Keys.onRightPressed: root.moveFocus(1, 0)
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
            icon: "pwShutdown"
            iconPixel: 1
            meta: root.confirmAction === "" ? "" : "ещё раз"
        }

        Grid {
            id: grid

            width: parent.width
            columns: root.columns
            columnSpacing: Theme.s2
            rowSpacing: Theme.s2

            Repeater {
                model: root.actions

                PowerTile {
                    required property var modelData
                    required property int index

                    width: Math.floor((grid.width - (root.columns - 1) * grid.columnSpacing) / root.columns)
                    label: modelData.label
                    icon: modelData.icon
                    confirming: root.confirmAction === modelData.id
                    focused: root.focusIndex === index
                    onClicked: root.runAction(modelData)
                    onHoveredChanged: if (hovered) root.focusIndex = index
                }
            }
        }

        PixelText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.confirmAction === ""
                ? "выбери действие"
                : "нажми ещё раз, чтобы подтвердить"
            pixelSize: Theme.micro
            color: root.confirmAction === "" ? Theme.muted : Theme.alert
        }

        PanelFooter {
            width: parent.width
            hints: [
                { keys: "↑↓←→", label: "выбрать" },
                { keys: "enter", label: "подтвердить" },
                { keys: "esc", label: "закрыть" }
            ]
        }
    }
}
