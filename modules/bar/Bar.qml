import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../components"
import "../../services"
import "../../theme"
import "."

// Full-width bottom bar, 44 logical pixels tall. The window is a little
// taller than the plate so the cat can sit on its top edge; only the plate
// takes input.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property int plateHeight: Theme.barHeight
    readonly property int catOverhang: 22
    readonly property string screenName: root.modelData.name

    screen: root.modelData

    anchors {
        bottom: true
        left: true
        right: true
    }

    implicitHeight: root.plateHeight + root.catOverhang
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: root.plateHeight
    color: "transparent"

    WlrLayershell.namespace: "quickshell:mew-bar"

    mask: Region { item: plate }

    Item {
        id: plate

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }

        height: root.plateHeight

        PixelPanel {
            anchors.fill: parent
            notch: 4
            notchBottom: false
            borderWidth: 2
            padding: 0
            showShadow: false
            showHighlight: false
            fillColor: Theme.p.surface
            borderColor: Theme.p.outline
        }

        WaterTexture {
            anchors.fill: parent
            anchors.margins: 2
        }

        // Water line along the top edge of the plate.
        WaterLine {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            y: 2
            height: 6
            opacity: 0.6
        }

        Row {
            id: leftCluster

            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            BarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "paw"
                active: Panels.launcherShown && Panels.launcherScreen === root.screenName
                onClicked: Panels.toggleLauncher(root.screenName)
            }

            BarWorkspaces {
                anchors.verticalCenter: parent.verticalCenter
                screenName: root.screenName
                chipSize: 20
                visible: root.width > 720
            }
        }

        BarClock {
            anchors.centerIn: parent
            onClicked: Panels.toggleCalendar(root.screenName)
        }

        Row {
            id: rightCluster

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            BarAquarium {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.width > 1100
                swimmingRight: true
                variant: "gold"
            }

            BarStatus {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.width > 860
            }

            BarTray {
                anchors.verticalCenter: parent.verticalCenter
            }

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28

                BarButton {
                    anchors.fill: parent
                    icon: "bell"
                    tint: Settings.dnd ? Theme.p.disabled : Theme.attention
                    accent: Settings.dnd ? Theme.p.disabled : Theme.p.orange
                    active: Panels.notificationsShown
                        && Panels.notificationsScreen === root.screenName
                    onClicked: Panels.toggleNotifications(root.screenName)
                }

                Rectangle {
                    visible: Notifs.unread > 0 && !Settings.dnd
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: 8
                    height: 8
                    color: Theme.p.pink
                    border.width: 2
                    border.color: Theme.p.ink
                }
            }

            BarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "gear"
                active: Panels.quickSettingsShown
                    && Panels.quickSettingsScreen === root.screenName
                onClicked: Panels.toggleQuickSettings(root.screenName)
            }
        }

        // The cat lives above the plate's top edge, on the left corner.
        BarCat {
            x: 16
            y: -height + 2
            variant: "ginger"
        }
    }

    Component.onCompleted: {
        // Quickshell singletons are lazy: touch the ones the bar itself does
        // not bind to so their timers and IPC handlers come alive.
        Audio.volume;
        Brightness.percent;
        CapsLock.capsOn;
        SystemStats.cpu;
    }
}
