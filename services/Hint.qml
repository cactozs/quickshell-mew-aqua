pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

// One hover hint at a time for the bar. Controls call show(text, item) on
// enter and hide() on exit; the bar draws the plank above its plate.
// A short delay keeps the text from flickering as the pointer crosses icons.
Singleton {
    id: root

    property string text: ""
    property var source: null
    property bool shown: false

    property string pendingText: ""
    property var pendingSource: null

    function show(text: string, source: var): void {
        if (text === "") {
            root.hide();
            return;
        }
        root.pendingText = text;
        root.pendingSource = source;
        delay.restart();
    }

    function hide(): void {
        delay.stop();
        root.shown = false;
    }

    Timer {
        id: delay

        interval: 320
        onTriggered: {
            root.text = root.pendingText;
            root.source = root.pendingSource;
            root.shown = true;
        }
    }
}
