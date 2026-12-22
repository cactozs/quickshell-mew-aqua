import QtQuick
import "../theme"

// Quiet explanatory line inside a settings card: smaller than a row, wraps,
// and keeps the same 8px side margin as SettingRow.
Item {
    id: root

    property string text: ""
    // Explanatory copy is secondary text, not a disabled control.
    property color color: Theme.muted

    implicitWidth: 200
    implicitHeight: label.implicitHeight + Theme.s2

    PixelText {
        id: label

        x: Theme.s2
        y: Theme.s1
        width: parent.width - Theme.s2 * 2
        text: root.text
        pixelSize: Theme.micro
        color: root.color
        wrapMode: Text.Wrap
    }
}
