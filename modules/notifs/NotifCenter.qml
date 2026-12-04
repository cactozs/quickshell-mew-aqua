import Quickshell
import Quickshell.Widgets
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.notificationsScreen === root.screenName
    panelWidth: 420
    panelHeight: 520
    panelNamespace: "quickshell:mew-notifs"
    onCloseRequested: Panels.closeAll()

    Column {
        anchors.fill: parent
        spacing: 10

        Row {
            width: parent.width
            spacing: 10

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "bell"
                color: Theme.attention
                accent: Theme.p.orange
                pixelSize: 2
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "уведомления"
                family: Theme.displayFont
                pixelSize: Theme.textLarge
                color: Theme.p.text
            }

            Item { width: 1; height: 1 }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: Notifs.unread > 0 ? String(Notifs.unread) : ""
                pixelSize: 10
                color: Theme.p.muted
            }
        }

        Row {
            width: parent.width
            spacing: 8

            PixelButton {
                width: Math.floor((parent.width - 8) / 2)
                text: Settings.dnd ? "днд: вкл" : "днд: выкл"
                active: Settings.dnd
                onClicked: Settings.dnd = !Settings.dnd
            }

            PixelButton {
                width: Math.floor((parent.width - 8) / 2)
                text: "очистить"
                onClicked: Notifs.clear()
            }
        }

        Item {
            width: parent.width
            height: parent.height - 86

            PixelPanel {
                anchors.fill: parent
                notch: 4
                borderWidth: 2
                padding: 0
                showShadow: false
                showHighlight: false
                fillColor: Theme.p.deepest
                borderColor: Theme.p.outline
            }

            ListView {
                id: list

                anchors.fill: parent
                anchors.margins: 8
                clip: true
                spacing: 8
                model: Notifs.list
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: row

                    required property var modelData
                    required property int index

                    width: list.width
                    implicitHeight: card.implicitHeight
                    height: implicitHeight

                    PixelPanel {
                        id: card

                        anchors.left: parent.left
                        anchors.right: parent.right
                        implicitHeight: body.implicitHeight + 20
                        notch: 4
                        borderWidth: 2
                        padding: 0
                        showShadow: false
                        fillColor: Theme.p.surface
                        borderColor: row.modelData.critical ? Theme.p.coral : Theme.p.outline

                        Column {
                            id: body

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 10
                            spacing: 6

                            Row {
                                width: parent.width
                                spacing: 8

                                Item {
                                    width: 20
                                    height: 20

                                    Image {
                                        anchors.centerIn: parent
                                        visible: (row.modelData.image ?? "") !== "" || (row.modelData.appIcon ?? "") !== ""
                                        source: (row.modelData.image ?? "") !== ""
                                            ? row.modelData.image
                                            : Quickshell.iconPath(row.modelData.appIcon ?? "", true)
                                        width: 18
                                        height: 18
                                        sourceSize.width: 18
                                        sourceSize.height: 18
                                        smooth: !Settings.pixelIcons
                                        mipmap: false
                                        antialiasing: false
                                        fillMode: Image.PreserveAspectFit
                                    }

                                    PixelIcon {
                                        anchors.centerIn: parent
                                        visible: (row.modelData.image ?? "") === "" && (row.modelData.appIcon ?? "") === ""
                                        name: "bell"
                                        color: row.modelData.critical ? Theme.p.coral : Theme.p.aqua
                                        accent: Theme.p.lemon
                                        pixelSize: 2
                                    }
                                }

                                Column {
                                    width: parent.width - 58
                                    spacing: 2

                                    PixelText {
                                        width: parent.width
                                        text: (row.modelData.appName ?? "система").toLowerCase()
                                        pixelSize: 10
                                        color: Theme.p.muted
                                        elide: Text.ElideRight
                                    }

                                    PixelText {
                                        width: parent.width
                                        text: row.modelData.summary ?? ""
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
                                        onClicked: Notifs.dismiss(row.modelData)
                                    }
                                }
                            }

                            PixelText {
                                width: parent.width
                                visible: (row.modelData.body ?? "") !== ""
                                text: row.modelData.body ?? ""
                                pixelSize: 10
                                color: Theme.p.muted
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }

                PixelText {
                    anchors.centerIn: parent
                    visible: Notifs.list.length === 0
                    text: "тихо... ни одной рыбки"
                    pixelSize: 14
                    color: Theme.p.muted
                }
            }
        }
    }
}
