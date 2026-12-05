import QtQuick
import "../theme"

// Slim 2px scrollbar for a ListView/GridView/Flickable. The caller anchors it
// to the top-right of the view; height follows the visible fraction.
Item {
    id: root

    property var flickable: null

    readonly property bool active: root.flickable !== null
        && root.flickable.contentHeight > root.flickable.height + 1

    visible: root.active
    width: Theme.border
    height: root.active
        ? Math.max(24, Math.round(root.flickable.height * root.flickable.height
            / root.flickable.contentHeight))
        : 0
    y: {
        if (!root.active)
            return 0;
        const span = Math.max(1, root.flickable.contentHeight - root.flickable.height);
        const maxY = root.flickable.height - root.height;
        return Math.max(0, Math.min(maxY, Math.round(root.flickable.contentY / span * maxY)));
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.line
    }
}
