import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../services"
import "../../theme"

PanelWindow {
    id: root

    readonly property bool centerOpen: Panels.notificationsScreen !== ""

    visible: (Notifs.popups.length > 0 || cards.implicitHeight > 0.5)
        && !centerOpen && !LockAuth.locked
    screen: Quickshell.screens[0] ?? null

    anchors {
        top: true
        right: true
    }
    margins.top: 10
    margins.right: 10

    implicitWidth: 360
    implicitHeight: Math.max(1, cards.implicitHeight + 8)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:mew-notif-toasts"
    WlrLayershell.layer: WlrLayer.Overlay

    mask: Region { item: cards }

    Column {
        id: cards

        width: 340
        x: 10
        y: 4
        spacing: 8

        Repeater {
            model: Notifs.popups

            NotifCard {
                required property var modelData
                modelData: modelData
            }
        }
    }
}
