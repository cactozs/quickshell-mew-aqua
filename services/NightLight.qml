pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool enabled: false

    readonly property int temperature: Settings.nightLightTemp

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

    // wlsunset is detached, so a shell restart leaves it running. Probe once so
    // the toggle reflects reality instead of defaulting to off.
    Component.onCompleted: probe.running = true

    Process {
        id: probe

        command: ["pgrep", "-x", "wlsunset"]

        onExited: exitCode => {
            if (exitCode === 0)
                root.enabled = true;
        }
    }

    Timer {
        id: startTimer
        interval: 120
        onTriggered: {
            if (root.enabled)
                Quickshell.execDetached(["wlsunset", "-t", String(root.temperature),
                    "-T", "6500"]);
        }
    }

    // A new temperature while wlsunset already runs: restart it on the value.
    Connections {
        target: Settings

        function onNightLightTempChanged(): void {
            if (!root.enabled)
                return;
            Quickshell.execDetached(["pkill", "wlsunset"]);
            startTimer.restart();
        }
    }
}
