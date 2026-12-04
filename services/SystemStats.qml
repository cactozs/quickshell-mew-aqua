pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Cheap CPU/RAM sampler for the bar's mini meters.
Singleton {
    id: root

    property real cpu: 0
    property real ram: 0
    property bool ready: false
    property var previous: null

    function sample(): void {
        if (proc.running)
            return;
        proc.running = true;
    }

    Process {
        id: proc

        command: ["sh", "-c", "cat /proc/stat; cat /proc/meminfo"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const cpuLine = lines.find(line => line.startsWith("cpu "));
                if (cpuLine) {
                    const parts = cpuLine.trim().split(/\s+/).slice(1).map(Number);
                    const idle = (parts[3] ?? 0) + (parts[4] ?? 0);
                    const total = parts.reduce((sum, value) => sum + (Number.isFinite(value) ? value : 0), 0);
                    if (root.previous && total > root.previous.total) {
                        const totalDelta = total - root.previous.total;
                        const idleDelta = idle - root.previous.idle;
                        root.cpu = Math.max(0, Math.min(1, 1 - idleDelta / totalDelta));
                    }
                    root.previous = { total: total, idle: idle };
                }

                let memTotal = 0;
                let memAvailable = 0;
                for (const line of lines) {
                    if (line.startsWith("MemTotal:"))
                        memTotal = parseInt(line.replace(/\D+/g, ""), 10);
                    else if (line.startsWith("MemAvailable:"))
                        memAvailable = parseInt(line.replace(/\D+/g, ""), 10);
                }
                if (memTotal > 0)
                    root.ram = Math.max(0, Math.min(1, (memTotal - memAvailable) / memTotal));

                root.ready = true;
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: root.sample()
    }

    Component.onCompleted: root.sample()
}
