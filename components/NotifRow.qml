import Quickshell
import Quickshell.Widgets
import QtQuick
import "../theme"
import "../services"

// One notification line. Shared by the center and the toasts so the two
// never drift apart again.
Item {
    id: root

    required property var notification
    property bool last: false

    signal dismissed()

    readonly property string iconSource: {
        const image = root.notification.image ?? "";
        if (image !== "")
            return image;
        const icon = root.notification.appIcon ?? "";
        return icon !== "" ? Quickshell.iconPath(icon, true) : "";
    }
    readonly property bool critical: root.notification.critical ?? false
    readonly property bool hovered: mouse.containsMouse

    implicitHeight: body.implicitHeight + Theme.s2 * 2

    Rectangle {
        anchors.fill: parent
        color: root.hovered ? Theme.raised : "transparent"
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Theme.border
        color: root.critical ? Theme.alert : Theme.accent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Item {
        id: sign

        anchors.left: parent.left
        anchors.leftMargin: Theme.s2 + Theme.border
        anchors.top: parent.top
        anchors.topMargin: Theme.s2
        width: 20
        height: 20

        Image {
            anchors.centerIn: parent
            visible: root.iconSource !== ""
            source: root.iconSource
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
            visible: root.iconSource === ""
            name: "bell"
            color: root.critical ? Theme.alert : Theme.accent
            accent: Theme.muted
            pixelSize: 2
        }
    }

    Column {
        id: body

        anchors.left: sign.right
        anchors.leftMargin: Theme.s2
        anchors.right: parent.right
        anchors.rightMargin: Theme.s2
        anchors.top: parent.top
        anchors.topMargin: Theme.s2
        spacing: 2

        PixelText {
            width: parent.width
            text: (root.notification.appName ?? "система").toLowerCase()
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
            elide: Text.ElideRight
        }

        PixelText {
            width: parent.width
            text: root.notification.summary ?? ""
            pixelSize: Theme.body
            bold: true
            color: Theme.text
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
        }

        PixelText {
            width: parent.width
            visible: (root.notification.body ?? "") !== ""
            text: root.notification.body ?? ""
            pixelSize: Theme.micro
            color: Theme.muted
            wrapMode: Text.Wrap
            maximumLineCount: 3
        }
    }

    Item {
        id: closeButton

        anchors.right: parent.right
        anchors.rightMargin: Theme.s1
        anchors.top: parent.top
        anchors.topMargin: Theme.s1
        width: 18
        height: 18
        visible: root.hovered

        PixelIcon {
            anchors.centerIn: parent
            name: "close"
            color: closeArea.containsMouse ? Theme.alert : Theme.muted
            pixelSize: 2
        }

        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.dismissed()
        }
    }

    Rule {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: !root.last
        color: Theme.alpha(Theme.line, 0.45)
    }
}
