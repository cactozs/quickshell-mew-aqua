import Quickshell
import Quickshell.Widgets
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

Item {
    id: root

    required property var modelData

    implicitWidth: 340
    implicitHeight: card.implicitHeight

    function iconSource(): string {
        const icon = root.modelData.appIcon ?? "";
        const image = root.modelData.image ?? "";
        if (image !== "")
            return image;
        if (icon !== "")
            return Quickshell.iconPath(icon, true);
        return "";
    }

    PixelPanel {
        id: card

        anchors.left: parent.left
        anchors.right: parent.right
        implicitHeight: content.implicitHeight + 24
        notch: 4
        borderWidth: 2
        padding: 0
        fillColor: Theme.p.surface
        borderColor: root.modelData.critical ? Theme.p.coral : Theme.p.aqua
        highlightColor: Qt.lighter(Theme.p.surface, 1.18)
        shadeColor: Qt.darker(Theme.p.surface, 1.24)
        shadowColor: Theme.p.shadow
        shadowOpacity: 0.55
        shadowOffsetX: 2
        shadowOffsetY: 2

        Column {
            id: content

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            Row {
                width: parent.width
                spacing: 8

                Item {
                    width: 24
                    height: 24

                    Image {
                        anchors.centerIn: parent
                        visible: root.iconSource() !== ""
                        source: root.iconSource()
                        width: 20
                        height: 20
                        sourceSize.width: 20
                        sourceSize.height: 20
                        smooth: !Settings.pixelIcons
                        mipmap: false
                        antialiasing: false
                        fillMode: Image.PreserveAspectFit
                    }

                    PixelIcon {
                        anchors.centerIn: parent
                        visible: root.iconSource() === ""
                        name: "bell"
                        color: root.modelData.critical ? Theme.p.coral : Theme.p.aqua
                        accent: Theme.p.lemon
                        pixelSize: 2
                    }
                }

                Column {
                    width: parent.width - 62
                    spacing: 2

                    PixelText {
                        width: parent.width
                        text: (root.modelData.appName ?? "система").toLowerCase()
                        pixelSize: 10
                        color: Theme.p.muted
                        elide: Text.ElideRight
                    }

                    PixelText {
                        width: parent.width
                        text: root.modelData.summary ?? ""
                        pixelSize: 12
                        bold: true
                        color: Theme.p.text
                        wrapMode: Text.Wrap
                    }
                }

                Item {
                    width: 18
                    height: 18

                    PixelIcon {
                        anchors.centerIn: parent
                        name: "close"
                        color: closeArea.containsMouse ? Theme.p.coral : Theme.p.muted
                        pixelSize: 1
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Notifs.dismiss(root.modelData)
                    }
                }
            }

            PixelText {
                width: parent.width
                visible: (root.modelData.body ?? "") !== ""
                text: root.modelData.body ?? ""
                pixelSize: 10
                color: Theme.p.muted
                wrapMode: Text.Wrap
            }
        }
    }
}
