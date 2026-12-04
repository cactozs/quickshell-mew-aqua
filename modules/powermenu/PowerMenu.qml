import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.powerMenuScreen === root.screenName
    panelWidth: 340
    panelHeight: 300
    panelNamespace: "quickshell:mew-powermenu"
    onCloseRequested: {
        root.confirmAction = "";
        Panels.closeAll();
    }

    property string confirmAction: ""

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
            icon: "close",
            dangerous: true,
            command: ["niri", "msg", "action", "quit", "--skip-confirmation"]
        },
        {
            id: "reboot",
            label: "перезагрузка",
            icon: "power",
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

    onOpenChanged: {
        if (root.open)
            root.confirmAction = "";
    }

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "питание"
        meta: root.confirmAction === "" ? "" : "ещё раз"
    }

    Column {
        id: actionsColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.s2
        spacing: 0

        Repeater {
            model: root.actions

            PanelRow {
                required property var modelData

                width: actionsColumn.width
                rowHeight: Theme.rowHLoose
                label: modelData.label
                icon: modelData.icon
                danger: modelData.dangerous && root.confirmAction === modelData.id
                marked: root.confirmAction === modelData.id
                value: modelData.dangerous && root.confirmAction === modelData.id ? "?" : ""
                onClicked: root.runAction(modelData)
            }
        }
    }

    PixelText {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        text: root.confirmAction === ""
            ? "выбери действие"
            : "нажми ещё раз, чтобы подтвердить"
        pixelSize: Theme.micro
        color: root.confirmAction === "" ? Theme.muted : Theme.alert
    }
}
