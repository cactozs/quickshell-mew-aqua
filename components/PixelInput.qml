import QtQuick
import "../theme"

// Sunken pixel search/input field with a paw magnifier and a hard cursor.
Item {
    id: root

    property alias text: input.text
    property string placeholder: "поиск"
    property color accent: Theme.p.aqua
    property bool fieldActive: input.activeFocus

    signal accepted()
    signal escapePressed()
    signal upPressed()
    signal downPressed()

    implicitHeight: 36

    function forceFocus(): void {
        input.forceActiveFocus();
    }

    PixelPanel {
        anchors.fill: parent
        notch: 4
        borderWidth: 2
        padding: 0
        showShadow: false
        showHighlight: false
        fillColor: Theme.p.deepest
        borderColor: root.fieldActive ? root.accent : Theme.p.outline
    }

    PixelIcon {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        color: root.fieldActive ? root.accent : Theme.p.muted
        accent: Theme.p.mint
        dark: Theme.p.ink
        pixelSize: 2
    }

    PixelText {
        anchors.left: input.left
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        pixelSize: 12
        color: Theme.p.muted
    }

    TextInput {
        id: input

        anchors.left: parent.left
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 20
        clip: true

        color: Theme.p.text
        font.family: Theme.uiFont
        font.pixelSize: 14
        font.hintingPreference: Font.PreferFullHinting
        renderType: Text.NativeRendering
        selectByMouse: true
        selectionColor: Theme.p.pink
        selectedTextColor: Theme.p.ink
        verticalAlignment: TextInput.AlignVCenter

        onAccepted: root.accepted()
        Keys.onEscapePressed: event => {
            root.escapePressed();
            event.accepted = true;
        }
        Keys.onUpPressed: event => {
            root.upPressed();
            event.accepted = true;
        }
        Keys.onDownPressed: event => {
            root.downPressed();
            event.accepted = true;
        }

        cursorDelegate: Rectangle {
            width: 2
            height: 16
            color: Theme.p.pink
        }
    }
}
