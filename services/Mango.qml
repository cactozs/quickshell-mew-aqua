pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Mango IPC bridge (mmsg): tags stand in for niri's workspaces and the layout
// watcher reports the active xkb layout. Mirrors services/Niri.qml, so
// services/Compositor.qml can pick either one.
Singleton {
    id: root

    property var monitors: []
    property var keyboardLayouts: ({ names: [], currentIdx: 0 })
    property string focusedMonitor: ""
    property string lastLayout: ""

    readonly property var workspaces: root.workspacesFrom(root.monitors)

    readonly property string focusedOutput: {
        if (root.focusedMonitor !== "")
            return root.focusedMonitor;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    readonly property string currentLayout: root.layoutShortName(
        root.keyboardLayouts.names[root.keyboardLayouts.currentIdx] ?? "")

    readonly property var quitCommand: ["mmsg", "dispatch", "quit"]

    // mmsg does not expose window geometry; the bar never auto-hides here.
    readonly property bool focusedFullscreen: false

    function layoutShortName(name: string): string {
        if (name === "")
            return "";
        const known = { "English (US)": "us", "Russian": "ru" };
        return known[name] ?? name.slice(0, 2).toLowerCase();
    }

    // mmsg keeps tags per monitor; flatten them into the niri workspace shape.
    function workspacesFrom(list: var): var {
        const out = [];
        for (const monitor of (list ?? [])) {
            for (const tag of (monitor.tags ?? [])) {
                out.push({
                    idx: tag.index,
                    output: monitor.name,
                    is_focused: tag.is_active && monitor.name === root.focusedMonitor,
                    is_active: tag.is_active,
                    is_urgent: tag.is_urgent ?? false,
                    active_window_id: tag.client_count > 0 ? tag.index : null
                });
            }
        }
        return out;
    }

    function workspacesFor(output: string): var {
        return root.workspaces
            .filter(w => w.output === output)
            .sort((a, b) => a.idx - b.idx);
    }

    function focusWorkspace(idx: int, output: string): void {
        if (output === "") {
            Quickshell.execDetached(["mmsg", "dispatch", "view," + idx]);
            return;
        }
        Quickshell.execDetached(["sh", "-c",
            "mmsg dispatch focusmon \"$0\" && mmsg dispatch view \"$1\"",
            output, String(idx)]);
    }

    function quit(): void {
        Quickshell.execDetached(root.quitCommand);
    }

    // mango offers no DPMS wake on input, so the idle lock leaves the outputs
    // on instead of risking a screen that cannot come back.
    function powerOffMonitors(): void {
    }

    function handleMonitors(line: string): void {
        if (line === "")
            return;
        let ev = null;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            return;
        }
        if (ev && Array.isArray(ev.monitors))
            root.monitors = ev.monitors;
    }

    function handleLayout(line: string): void {
        if (line === "")
            return;
        let ev = null;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            return;
        }
        const name = ev?.layout ?? "";
        if (name === "")
            return;
        const changed = root.lastLayout !== "" && name !== root.lastLayout;
        root.keyboardLayouts = { names: [name], currentIdx: 0 };
        if (changed)
            Osd.show("layout", -1, root.layoutShortName(name));
        root.lastLayout = name;
    }

    function handleFocus(line: string): void {
        if (line === "")
            return;
        let ev = null;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            return;
        }
        const monitor = ev?.monitor ?? "";
        if (monitor !== "")
            root.focusedMonitor = monitor;
    }

    Process {
        id: monitorsProc

        command: ["mmsg", "watch", "all-monitors"]
        running: true

        stdout: SplitParser {
            onRead: line => root.handleMonitors(line)
        }

        onExited: monitorsRestart.restart()
    }

    Timer {
        id: monitorsRestart

        interval: 1000
        onTriggered: monitorsProc.running = true
    }

    Process {
        id: layoutProc

        command: ["mmsg", "watch", "keyboardlayout"]
        running: true

        stdout: SplitParser {
            onRead: line => root.handleLayout(line)
        }

        onExited: layoutRestart.restart()
    }

    Timer {
        id: layoutRestart

        interval: 1000
        onTriggered: layoutProc.running = true
    }

    Process {
        id: focusProc

        command: ["mmsg", "watch", "focusing-client"]
        running: true

        stdout: SplitParser {
            onRead: line => root.handleFocus(line)
        }

        onExited: focusRestart.restart()
    }

    Timer {
        id: focusRestart

        interval: 1000
        onTriggered: focusProc.running = true
    }
}
