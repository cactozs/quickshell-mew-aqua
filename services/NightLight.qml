pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool enabled: false

    function setEnabled(value: bool): void {
        root.enabled = value;
        if (value) {
            Quickshell.execDetached(["pkill", "wlsunset"]);
            startTimer.restart();
        } else {
            Quickshell.execDetached(["pkill", "wlsunset"]);
        }
    }

    function toggle(): void {
        root.setEnabled(!root.enabled);
    }

    Timer {
        id: startTimer
        interval: 120
        onTriggered: {
            if (root.enabled)
                Quickshell.execDetached(["wlsunset", "-t", "4200", "-T", "6500"]);
        }
    }
}
