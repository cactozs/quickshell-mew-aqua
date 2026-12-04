pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Clipboard history through cliphist. The store itself is fed by
// `wl-paste --watch cliphist store` from the niri autostart; this singleton
// only lists, decodes and prunes it. Entries keep the raw `cliphist list`
// line so decode/delete can be handed back verbatim.
Singleton {
    id: root

    // [{ id, preview, binary, line }], newest first.
    property var entries: []
    property bool loading: false
    property bool available: true
    property string error: ""

    function process(text: string): void {
        const out = [];
        const lines = String(text ?? "").split("\n");
        for (const line of lines) {
            if (line === "")
                continue;
            const tab = line.indexOf("\t");
            if (tab <= 0)
                continue;
            const id = parseInt(line.slice(0, tab), 10);
            if (isNaN(id))
                continue;

            const raw = line.slice(tab + 1);
            const binary = raw.indexOf("[[ binary data") === 0;
            // cliphist escapes newlines inside an entry as a literal "\n".
            const preview = binary
                ? "изображение"
                : raw.replace(/\\n/g, " ⏎ ").replace(/\s+/g, " ").trim() || "пусто";
            out.push({
                id: id,
                preview: preview,
                binary: binary,
                line: line
            });
        }
        root.entries = out;
    }

    function reload(): void {
        if (list.running)
            return;
        root.loading = true;
        list.running = true;
    }

    // Both actions pass the raw list line as "$0" so clipboard content is
    // never parsed by the shell.
    function copy(entry: var): void {
        if (!entry || entry.line === "")
            return;
        Quickshell.execDetached(["sh", "-c",
            "printf '%s\\n' \"$0\" | cliphist decode | wl-copy", entry.line]);
    }

    function remove(line: string): void {
        if (line === "")
            return;
        // Drop the row now: cliphist writes asynchronously and a stale row
        // would decode into an empty clipboard.
        root.entries = root.entries.filter(entry => entry.line !== line);
        Quickshell.execDetached(["sh", "-c",
            "printf '%s\\n' \"$0\" | cliphist delete", line]);
        reloadDelay.restart();
    }

    function wipe(): void {
        root.entries = [];
        Quickshell.execDetached(["cliphist", "wipe"]);
        reloadDelay.restart();
    }

    // cliphist needs a moment to settle after a delete or wipe.
    Timer {
        id: reloadDelay

        interval: 200
        onTriggered: root.reload()
    }

    Process {
        id: list

        command: ["cliphist", "list"]

        stdout: StdioCollector {
            id: output
        }

        onExited: (code, status) => {
            root.loading = false;
            if (code !== 0) {
                root.available = false;
                root.error = "cliphist exited with " + code;
                root.entries = [];
                return;
            }
            root.available = true;
            root.error = "";
            root.process(output.text);
        }
    }
}
