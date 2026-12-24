pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Backlight state from sysfs: reading two files a second is free, while
// spawning brightnessctl every second was a process per tick. Setting still
// goes through brightnessctl, which picks the device and handles the
// brightness permissions the same way the media keys do.
Singleton {
    id: root

    property real percent: 0
    property bool available: false
    property bool hasRead: false
    // Directory under /sys/class/backlight, found once at startup.
    property string node: ""

    function readLevel(): void {
        const max = parseFloat(maxFile.text());
        const value = parseFloat(brightFile.text());
        if (!Number.isFinite(max) || max <= 0 || !Number.isFinite(value)) {
            root.available = false;
            return;
        }
        const level = Math.max(0, Math.min(100, value / max * 100));
        root.available = true;
        if (!root.hasRead) {
            root.percent = level;
            root.hasRead = true;
            return;
        }
        if (Math.abs(level - root.percent) < 0.5)
            return;
        root.percent = level;
        Osd.show("brightness", level / 100, Math.round(level) + "%");
    }

    function setPercent(value: real): void {
        const clamped = Math.max(1, Math.min(100, Math.round(value)));
        Quickshell.execDetached(["brightnessctl", "set", clamped + "%"]);
        root.percent = clamped;
        root.available = true;
        Osd.show("brightness", clamped / 100, clamped + "%");
    }

    Process {
        id: nodeProbe

        command: ["sh", "-c", "printf '%s\\n' /sys/class/backlight/*"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const dirs = text.split("\n")
                    .map(line => line.trim())
                    .filter(line => line !== "" && !line.includes("*"));
                if (dirs.length > 0)
                    root.node = dirs[0];
            }
        }
    }

    FileView {
        id: brightFile

        path: root.node === "" ? "" : root.node + "/brightness"
        preload: false
        blockAllReads: true
        printErrors: false

        onTextChanged: root.readLevel()
    }

    FileView {
        id: maxFile

        path: root.node === "" ? "" : root.node + "/max_brightness"
        preload: false
        blockAllReads: true
        printErrors: false

        onTextChanged: root.readLevel()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.node !== ""

        onTriggered: {
            brightFile.reload();
            maxFile.reload();
        }
    }
}
