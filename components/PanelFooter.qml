import QtQuick
import "../theme"

// Key hint row under a panel: KeyCap pairs, one per shortcut the surface
// listens to. Every popup teaches its keyboard the same way instead of
// leaving the bindings to the README.
Item {
    id: root

    // [{ keys: "↑↓", label: "выбрать" }, ...]
    property var hints: []
    property bool alignRight: false

    readonly property bool empty: root.hints.length === 0

    implicitWidth: row.width
    implicitHeight: row.height
    visible: !root.empty

    Row {
        id: row

        x: root.alignRight ? root.width - width : 0
        y: 0
        spacing: Theme.s2

        Repeater {
            model: root.hints

            Row {
                required property var modelData

                spacing: Theme.s1

                KeyCap {
                    text: modelData.keys ?? ""
                }

                PixelText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label ?? ""
                    pixelSize: Theme.micro
                    color: Theme.muted
                }
            }
        }
    }
}
