import QtQuick
import "../theme"

// Text with integer sizing, no antialiased scaling and an optional hard
// one-pixel-step shadow. Keep pixelSize even.
Item {
    id: root

    property string text: ""
    property color color: Theme.p.text
    property color shadowColor: Theme.p.ink
    property int pixelSize: Theme.textBody
    property string family: Theme.uiFont
    property bool bold: false
    property bool shadow: false
    property int shadowOffset: 2
    property int horizontalAlignment: Text.AlignLeft
    property int verticalAlignment: Text.AlignVCenter
    property int wrapMode: Text.NoWrap
    property int elide: Text.ElideNone
    property real lineHeight: 0.92

    implicitWidth: main.implicitWidth
    implicitHeight: main.implicitHeight

    Text {
        id: shadowText

        visible: root.shadow
        x: root.shadowOffset
        y: root.shadowOffset
        width: main.width
        height: main.height
        text: root.text
        color: root.shadowColor
        opacity: 0.72
        font.family: root.family
        font.pixelSize: root.pixelSize
        font.weight: root.bold ? Font.Bold : Font.Normal
        font.hintingPreference: Font.PreferFullHinting
        renderType: Text.NativeRendering
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: root.verticalAlignment
        wrapMode: root.wrapMode
        elide: root.elide
        lineHeight: root.lineHeight
        lineHeightMode: Text.ProportionalHeight
        textFormat: Text.PlainText
    }

    Text {
        id: main

        anchors.fill: parent
        text: root.text
        color: root.color
        font.family: root.family
        font.pixelSize: root.pixelSize
        font.weight: root.bold ? Font.Bold : Font.Normal
        font.hintingPreference: Font.PreferFullHinting
        renderType: Text.NativeRendering
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: root.verticalAlignment
        wrapMode: root.wrapMode
        elide: root.elide
        lineHeight: root.lineHeight
        lineHeightMode: Text.ProportionalHeight
        textFormat: Text.PlainText
    }
}
