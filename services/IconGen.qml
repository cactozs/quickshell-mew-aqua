pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Icon set drawn by a text-to-image model instead of the theme. Generation runs
// one request at a time through services/gen-icon.sh, writes 96px PNGs into
// state/ai-icons/ and remembers them in state/ai-icons.json, so nothing is ever
// generated twice. Everything here is off until Settings.aiIcons is on.
Singleton {
    id: root

    readonly property string apiKey: Quickshell.env("NVIDIA_API_KEY") ?? ""
    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string scriptPath: root.home + "/.config/quickshell/services/gen-icon.sh"
    readonly property string iconDir: root.home + "/.config/quickshell/state/ai-icons"
    readonly property string manifestPath: root.home + "/.config/quickshell/state/ai-icons.json"

    // app id -> absolute path of the generated PNG
    property var icons: ({})
    property var queue: []
    property string currentId: ""
    property string currentTarget: ""
    property bool busy: false
    property int done: 0
    property int total: 0
    property string error: ""

    function iconFor(appId: string): string {
        return root.icons[appId] ?? "";
    }

    function promptFor(name: string, hint: string): string {
        const subject = hint !== "" ? name + " (" + hint + ")" : name;
        return "App icon for \"" + subject + "\", designed as a tiny square launcher tile. "
            + "Bold flat pixel-art, 16-bit game style: one centred object, thick dark outline, "
            + "three flat colours, high contrast, simple readable silhouette, no text, "
            + "no letters, no frame, plain deep navy background.";
    }

    // Everything the launcher can show that has no icon yet.
    function pending(): var {
        const values = DesktopEntries.applications?.values ?? [];
        const out = [];
        for (let i = 0; i < (values.length ?? 0); i++) {
            const entry = values[i];
            if (!entry || entry.noDisplay || root.icons[entry.id])
                continue;
            out.push(entry);
        }
        return out;
    }

    function start(): void {
        if (root.busy) {
            root.stop();
            return;
        }
        root.error = "";
        if (root.apiKey === "") {
            root.error = "нет NVIDIA_API_KEY в окружении";
            return;
        }
        root.queue = root.pending();
        root.total = root.queue.length;
        root.done = 0;
        if (root.total === 0)
            return;
        Settings.aiIcons = true;
        root.busy = true;
        root.next();
    }

    function stop(): void {
        root.busy = false;
        root.queue = [];
        root.currentId = "";
        generator.running = false;
    }

    function clear(): void {
        root.stop();
        root.icons = ({});
        root.done = 0;
        root.total = 0;
        root.error = "";
        manifest.setText("{}");
    }

    function next(): void {
        if (!root.busy || root.queue.length === 0) {
            root.busy = false;
            root.currentId = "";
            return;
        }
        const entry = root.queue[0];
        root.queue = root.queue.slice(1);
        root.currentId = entry.id ?? "";
        root.currentTarget = root.iconDir + "/"
            + String(entry.id ?? "app").replace(/[^A-Za-z0-9._-]/g, "_") + ".png";
        generator.command = ["sh", root.scriptPath,
            root.promptFor(entry.name ?? entry.id ?? "app",
                String(entry.comment ?? "").slice(0, 80)),
            root.currentTarget];
        generator.running = true;
    }

    function remember(appId: string, path: string): void {
        const nextIcons = Object.assign({}, root.icons);
        nextIcons[appId] = path;
        root.icons = nextIcons;
        manifest.setText(JSON.stringify(root.icons, null, 2));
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
                console.warn("mew.aqua: icon manifest parse failed:", e);
            }
        }
    }

    Process {
        id: generator

        stderr: StdioCollector {
            id: errors
        }

        onExited: (code, status) => {
            const message = String(errors.text ?? "").trim();
            if (code !== 0) {
                root.error = message.split("\n")[0] || ("код " + code);
                root.busy = false;
                root.currentId = "";
                console.warn("mew.aqua: icon generation failed:", message);
                return;
            }
            const id = root.currentId;
            const target = root.currentTarget;
            root.done += 1;
            root.remember(id, target);
            root.next();
        }
    }

    IpcHandler {
        target: "icons"

        function generate(): void { root.start(); }
        function stop(): void { root.stop(); }
        function clear(): void { root.clear(); }
        function count(): string { return String(Object.keys(root.icons).length); }
        function state(): string { return root.busy ? "busy " + root.done + "/" + root.total : (root.error || "idle"); }
    }
}

