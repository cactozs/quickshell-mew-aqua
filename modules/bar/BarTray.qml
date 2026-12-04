import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../components"
import "../../theme"

Row {
    id: root

    spacing: 4

    QsMenuAnchor {
        id: menuAnchor
    }

    Repeater {
        model: SystemTray.items

        Item {
            id: item

            required property SystemTrayItem modelData
            property bool hovered: false

            width: 20
            height: 20

            PixelPanel {
                anchors.fill: parent
                notch: 4
                borderWidth: 2
                padding: 0
                showShadow: false
                showHighlight: item.hovered
                fillColor: Theme.p.surface
                borderColor: item.hovered ? Theme.p.aqua : Theme.p.outline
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
