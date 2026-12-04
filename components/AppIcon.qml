import QtQuick
import "../services"

// One app icon slot, in priority order: the pixel-art copy of the real icon
// (services/PixelIcons.qml), then a generated icon (services/IconGen.qml), then
// the theme icon at native quality. Each source only counts once it has
// actually loaded, so a stale cache entry falls through instead of going blank.
Item {
    id: root

    property string source: ""
    property string appId: ""
    property int size: 20

    readonly property string pixel: root.appId !== "" && Settings.pixelIcons
        ? PixelIcons.iconFor(root.appId) : ""
    // Both icon sets stay separate: pixel copies keep the real artwork, the
    // model draws its own, so mixing them in one list looks like a bug.
    readonly property string generated: root.pixel === "" && !Settings.pixelIcons
        && root.appId !== "" && Settings.aiIcons
        ? IconGen.iconFor(root.appId) : ""

    readonly property bool pixelReady: pixelIcon.status === Image.Ready && root.pixel !== ""
    readonly property bool generatedReady: !root.pixelReady
        && root.generated !== "" && generatedIcon.status === Image.Ready
    readonly property bool hasIcon: root.pixelReady || root.generatedReady

    implicitWidth: root.size
    implicitHeight: root.size

    Image {
        id: pixelIcon

        anchors.fill: parent
        visible: root.pixelReady
        source: root.pixel
        fillMode: Image.PreserveAspectFit
        // Native size is grid * 4, i.e. exactly the device pixels of the slot,
        // so nothing is resampled and every block stays a hard square.
        smooth: false
        mipmap: false
    }

    Image {
        id: generatedIcon

        anchors.fill: parent
        visible: root.generatedReady
        source: root.generated
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectCrop
        mipmap: true
    }

    Image {
        anchors.fill: parent
        visible: !root.hasIcon
        source: root.source
        sourceSize.width: root.size
        sourceSize.height: root.size
        fillMode: Image.PreserveAspectFit
        mipmap: true
    }
}
