import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Small results menu for the OCR panel: DuckDuckGo web rows, or similar-image
// rows from the reverse image search. Click opens the page in the browser,
// Esc goes back to the OCR panel.
PixelPopup {
    id: root

    readonly property bool images: Panels.searchKind === "images"
    readonly property bool loading: root.images ? ImageSearch.loading : WebSearch.loading
    readonly property string error: root.images ? ImageSearch.error : WebSearch.error
    readonly property var entries: root.images ? ImageSearch.results : WebSearch.results

    open: Panels.searchScreen === root.screenName
    panelWidth: 440
    panelHeight: 380
    panelNamespace: "quickshell:mew-search"
    onCloseRequested: Panels.closeSearch()

    function openResult(entry): void {
        if (!entry || entry.url === "")
            return;
        Quickshell.execDetached(["xdg-open", entry.url]);
        Panels.closeSearch();
    }

    PanelTitle {
        id: titleBar

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: root.images ? "похожие картинки" : "duckduckgo"
        icon: "search"
        meta: root.loading ? "ищу…"
            : root.error !== "" ? "ошибка"
            : String(root.entries.length)
    }

    ListView {
        id: list

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: titleBar.bottom
        anchors.topMargin: Theme.s2
        anchors.bottom: parent.bottom
        clip: true
        model: root.entries
        spacing: Theme.s1
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: row

            required property var modelData
            required property int index

            property bool hovered: false

            width: list.width
            height: 60

            Rectangle {
                anchors.fill: parent
                color: row.hovered ? Theme.raised : "transparent"

                Behavior on color {
                    enabled: Theme.motion
                    ColorAnimation { duration: Theme.animFast }
                }
            }

            // Image hits carry a preview thumbnail on the left.
            Rectangle {
                id: thumbFrame

                anchors.left: parent.left
                anchors.leftMargin: Theme.s2
                anchors.verticalCenter: parent.verticalCenter
                width: 80
                height: 48
                color: Theme.scrim
                border.width: Theme.border
                border.color: Theme.line
                visible: root.images

                Image {
                    anchors.fill: parent
                    anchors.margins: Theme.border
                    source: root.images && row.modelData.thumb
                        ? row.modelData.thumb : ""
                    sourceSize.width: width * 2
                    sourceSize.height: height * 2
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
            }

            PixelText {
                anchors.left: root.images ? thumbFrame.right : parent.left
                anchors.leftMargin: Theme.s2
                anchors.right: parent.right
                anchors.rightMargin: Theme.s2
                anchors.top: parent.top
                anchors.topMargin: Theme.s1
                text: row.modelData.title
                pixelSize: Theme.body
                bold: true
                color: Theme.text
                elide: Text.ElideRight
            }

            PixelText {
                anchors.left: root.images ? thumbFrame.right : parent.left
                anchors.leftMargin: Theme.s2
                anchors.right: parent.right
                anchors.rightMargin: Theme.s2
                anchors.top: parent.top
                anchors.topMargin: 24
                visible: !root.images
                text: row.modelData.snippet ?? ""
                pixelSize: Theme.micro
                color: Theme.muted
                elide: Text.ElideRight
            }

            PixelText {
                anchors.left: root.images ? thumbFrame.right : parent.left
                anchors.leftMargin: Theme.s2
                anchors.right: parent.right
                anchors.rightMargin: Theme.s2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Theme.s1
                text: row.modelData.domain
                family: Theme.monoFont
                pixelSize: Theme.micro
                color: Theme.accent
                elide: Text.ElideRight
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: row.hovered = true
                onExited: row.hovered = false
                onClicked: root.openResult(row.modelData)
            }
        }

        EmptyState {
            anchors.centerIn: parent
            visible: root.entries.length === 0
            icon: "search"
            title: root.loading ? "ищу…"
                : root.error !== "" ? root.error
                : "ничего не нашлось"
            hint: root.loading ? "" : "попробуй другой фрагмент"
        }
    }

    Item {
        anchors.right: parent.right
        anchors.rightMargin: -Theme.s1
        anchors.top: list.top
        anchors.bottom: list.bottom
        width: Theme.border

        PixelScrollBar {
            anchors.left: parent.left
            anchors.right: parent.right
            flickable: list
        }
    }
}
