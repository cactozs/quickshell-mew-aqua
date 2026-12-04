import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../components"
import "../../theme"

// Tray icons are bare 24px controls with a hover fill.
Row {
    id: root

    spacing: Theme.s1

    QsMenuAnchor {
        id: menuAnchor
    }

    Repeater {
        model: SystemTray.items

        Item {
            id: item

            required property SystemTrayItem modelData
            property bool hovered: false

            width: Theme.control
            height: Theme.control

            Rectangle {
                anchors.fill: parent
                color: item.hovered ? Theme.raised : "transparent"
            }

            IconImage {
                anchors.centerIn: parent
                source: item.modelData.icon
                implicitSize: 16
                backer.smooth: false
                backer.mipmap: false
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                onEntered: item.hovered = true
                onExited: item.hovered = false

                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) {
                        item.modelData.secondaryActivate();
                        return;
                    }
                    if (mouse.button === Qt.RightButton && item.modelData.hasMenu) {
                        menuAnchor.menu = item.modelData.menu;
                        menuAnchor.anchor.item = item;
                        menuAnchor.anchor.edges = Edges.Top;
                        menuAnchor.open();
                        return;
                    }
                    if (mouse.button === Qt.LeftButton) {
                        if (item.modelData.onlyMenu && item.modelData.hasMenu) {
                            menuAnchor.menu = item.modelData.menu;
                            menuAnchor.anchor.item = item;
                            menuAnchor.anchor.edges = Edges.Top;
                            menuAnchor.open();
                        } else {
                            item.modelData.activate();
                        }
                    }
                }
            }
        }
    }
}
