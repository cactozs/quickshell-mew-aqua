import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

// Result of circle-to-search: the crop, the recognized text and what to do
// with it. Esc closes.
PixelPopup {
    id: root

    open: Panels.ocrScreen === root.screenName
    panelWidth: 520
    panelHeight: 460
    panelNamespace: "quickshell:mew-ocr"
    onCloseRequested: Panels.closeAll()

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "поиск по экрану"
        icon: "search"
        meta: Ocr.error !== "" ? "ошибка"
            : Ocr.text !== "" ? "текст найден" : ""
    }

    Rectangle {
        id: preview

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.s2
        height: 132
        color: Theme.scrim
        border.width: Theme.border
        border.color: Theme.line

        Image {
            anchors.fill: parent
            anchors.margins: Theme.border
            // Only bind while open: the crop file is written after cropPath is
            // set, so loading early would cache a failed open.
            source: root.open && Ocr.cropPath !== "" ? "file://" + Ocr.cropPath : ""
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: status === Image.Ready
        }
    }

    Rectangle {
        id: textFrame

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: preview.bottom
        anchors.topMargin: Theme.s2
        anchors.bottom: footer.top
        anchors.bottomMargin: Theme.s2
        color: Theme.scrim
        border.width: Theme.border
        border.color: Theme.line

        Flickable {
            id: flick

            anchors.fill: parent
            anchors.margins: Theme.s2
            clip: true
            contentWidth: width
            contentHeight: textEdit.contentHeight
            boundsBehavior: Flickable.StopAtBounds

            TextEdit {
                id: textEdit

                width: flick.width
                readOnly: true
                selectByMouse: true
                text: Ocr.error !== "" ? Ocr.error
                    : Ocr.text !== "" ? Ocr.text : "текст не найден"
                color: Ocr.text !== "" && Ocr.error === "" ? Theme.text : Theme.muted
                font.family: Theme.monoFont
                font.pixelSize: Theme.body
                font.hintingPreference: Font.PreferFullHinting
                renderType: Text.NativeRendering
                wrapMode: TextEdit.Wrap
                selectionColor: Theme.dot
                selectedTextColor: Theme.ink
            }
        }
    }

    Row {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 28
        spacing: Theme.s2

        PixelButton {
            height: parent.height
            text: "копировать"
            active: Ocr.text !== ""
            onClicked: Ocr.copyText()
        }

        PixelButton {
            height: parent.height
            text: "искать в duckduckgo"
            onClicked: Ocr.searchText()
        }

        PixelButton {
            height: parent.height
            text: "поиск по картинке"
            onClicked: Ocr.searchImage()
        }
    }
}
