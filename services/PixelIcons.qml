pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Pixel-art versions of the real app icons: the original artwork is downscaled
// to a small grid and blown back up without filtering, so every icon keeps its
// own shape and colour instead of being invented by a model. One batch run
// through services/pixelate-icons.sh, results cached in state/pixel-icons/.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string scriptPath: root.home + "/.config/quickshell/services/pixelate-icons.sh"
    readonly property string iconDir: root.home + "/.config/quickshell/state/pixel-icons"
    readonly property string manifestPath: root.home + "/.config/quickshell/state/pixel-icons.json"
    // Grid cells per icon. The slot is 20px wide, so 10 gives 2px blocks (4
    // device pixels on a 2x screen) — the same chunky step as the PixelIcon set.
    readonly property int grid: 16

    // app id -> absolute path of the pixel-art PNG
    property var icons: ({})
    property bool busy: false
    property int total: 0
    property int done: 0
    property string error: ""

    function iconFor(appId: string): string {
        return root.icons[appId] ?? "";
    }

    function start(): void {
        if (root.busy)
            return;

        const values = DesktopEntries.applications?.values ?? [];
        const args = [];
        const wanted = [];
        for (let i = 0; i < (values.length ?? 0); i++) {
            const entry = values[i];
            if (!entry || entry.noDisplay || root.icons[entry.id])
                continue;
            const icon = entry.icon ?? "";
            if (icon === "")
                continue;
            args.push(entry.id, icon);
            wanted.push(entry.id);
        }

        root.error = "";
        root.done = 0;
        root.total = wanted.length;
        if (root.total === 0)
            return;

        root.busy = true;
        process.command = ["sh", root.scriptPath, root.iconDir, String(root.grid)].concat(args);
        process.running = true;
    }

    function clear(): void {
        root.busy = false;
        process.running = false;
        root.icons = ({});
        root.done = 0;
        root.total = 0;
        root.error = "";
        manifest.setText("{}");
    }

    readonly property var pending: {
        const values = DesktopEntries.applications?.values ?? [];
        let count = 0;
        for (let i = 0; i < (values.length ?? 0); i++) {
            const entry = values[i];
            if (entry && !entry.noDisplay && !root.icons[entry.id])
                count++;
        }
        return count;
    }

    FileView {
        id: manifest

        path: root.manifestPath
        preload: true
        printErrors: false

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (data && typeof data === "object")
                    root.icons = data;
            } catch (e) {
                console.warn("mew.aqua: pixel icon manifest parse failed:", e);
            }
        }
    }

    Process {
        id: process

        stdout: StdioCollector {
            id: output
        }

        onExited: (code, status) => {
            const nextIcons = Object.assign({}, root.icons);
            let ok = 0;
            const failures = [];
            const lines = String(output.text ?? "").split("\n");
            for (const line of lines) {
                if (line === "")
                    continue;
                const parts = line.split("\t");
                if (parts[0] === "OK" && parts.length >= 3) {
                    nextIcons[parts[1]] = parts[2];
                    ok++;
                } else if (parts[0] === "ERR") {
                    failures.push(parts[1] + ": " + (parts[2] ?? ""));
                }
            }
            root.icons = nextIcons;
            root.done = ok;
            root.busy = false;
            if (failures.length > 0) {
                root.error = failures[0];
                console.warn("mew.aqua: pixel icons:", failures.join(" | "));
            }
            manifest.setText(JSON.stringify(root.icons, null, 2));
        }
    }

    IpcHandler {
        target: "pixelicons"

        function generate(): void { root.start(); }
        function clear(): void { root.clear(); }
        function count(): string { return String(Object.keys(root.icons).length); }
        function state(): string {
            return root.busy ? "busy " + root.done + "/" + root.total
                             : (root.error || "idle");
        }
    }
}
