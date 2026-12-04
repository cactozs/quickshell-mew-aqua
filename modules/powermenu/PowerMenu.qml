import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.powerMenuScreen === root.screenName
    panelWidth: 420
    panelHeight: 250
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
            icon: "layout",
            color: Theme.p.aqua,
            dangerous: false,
            command: ["qs", "ipc", "call", "lock", "lock"]
        },
        {
            id: "sleep",
            label: "сон",
            icon: "moon",
            color: Theme.p.lilac,
            dangerous: false,
            command: ["systemctl", "suspend"]
        },
        {
            id: "logout",
            label: "выйти",
            icon: "close",
            color: Theme.p.orange,
            dangerous: true,
            command: ["niri", "msg", "action", "quit", "--skip-confirmation"]
        },
        {
            id: "reboot",
            label: "перезагрузка",
            icon: "power",
            color: Theme.p.coral,
            dangerous: true,
            command: ["systemctl", "reboot"]
        },
        {
            id: "shutdown",
            label: "выключить",
            icon: "power",
            color: Theme.p.error,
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

    Column {
        anchors.fill: parent
        spacing: 12

        Row {
            width: parent.width
            spacing: 10

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "power"
                color: Theme.p.coral
                accent: Theme.p.lemon
                pixelSize: 2
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "питание"
                family: Theme.displayFont
                pixelSize: Theme.textLarge
                color: Theme.p.text
            }
        }

        PixelText {
            width: parent.width
            text: root.confirmAction === ""
                ? "выбери действие"
                : "нажми ещё раз, чтобы подтвердить"
            pixelSize: 10
            color: root.confirmAction === "" ? Theme.p.muted : Theme.p.orange
        }

        Column {
            width: parent.width
            spacing: 8

            Repeater {
                model: root.actions

                Item {
                    id: actionRow

                    required property var modelData
                    required property int index

                    readonly property bool armed: root.confirmAction === modelData.id
                    property bool hovered: false

                    width: parent.width
                    height: 34

                    PixelPanel {
                        anchors.fill: parent
                        notch: 4
                        borderWidth: 2
                        padding: 0
                        showShadow: false
                        showHighlight: !actionRow.armed
                        fillColor: actionRow.armed ? Theme.alpha(actionRow.modelData.color, 0.18)
                            : actionRow.hovered ? Theme.p.raised
                            : Theme.p.deepest
                        borderColor: actionRow.armed ? actionRow.modelData.color
                            : actionRow.hovered ? Theme.p.aqua
                            : Theme.p.outline
                    }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        PixelIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: actionRow.modelData.icon
                            color: actionRow.modelData.color
                            accent: Theme.p.text
                            pixelSize: 2
                        }

                        PixelText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: actionRow.armed ? actionRow.modelData.label + " ?" : actionRow.modelData.label
                            pixelSize: 12
                            bold: actionRow.armed
                            color: actionRow.armed ? actionRow.modelData.color : Theme.p.text
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: actionRow.hovered = true
                        onExited: actionRow.hovered = false
                        onClicked: root.runAction(actionRow.modelData)
                    }
                }
            }
        }
    }
}
