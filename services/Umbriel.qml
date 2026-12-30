pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Umbriel IPC bridge: workspaces, keyboard layouts, focused output/window.
Singleton {
    id: root

    readonly property bool active: (Quickshell.env("UMBRIEL_SOCKET") ?? "") !== ""

    property var workspaces: []
    property var keyboardLayouts: ({ names: [], currentIdx: 0 })
    property var focusedWindow: null
    property string focusedOutputName: ""

    readonly property bool focusedFullscreen: !!(root.focusedWindow && root.focusedWindow.fullscreen)

    readonly property string focusedOutput: {
        if (root.focusedOutputName !== "")
            return root.focusedOutputName;
        const focused = root.workspaces.find(w => w.is_focused);
        if (focused)
            return focused.output ?? "";
        const active = root.workspaces.find(w => w.is_active);
        if (active)
            return active.output ?? "";
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    readonly property string currentLayout: root.layoutShortName(
        root.keyboardLayouts.names[root.keyboardLayouts.currentIdx] ?? "")

    readonly property var quitCommand: ["umbriel", "msg", "session-quit", "skip-confirmation"]

    property int reconnectDelay: 1000
    property bool wsDirty: false
    property bool kbDirty: false
    property bool focusDirty: false
    property bool outDirty: false

    function layoutShortName(name: string): string {
        if (name === "")
            return "";
        const known = { "English (US)": "us", "Russian": "ru" };
        return known[name] ?? name.slice(0, 2).toLowerCase();
    }

    function normalizeWorkspace(ws: var): var {
        const focusedWindow = ws.focused_window ?? "";
        const windowCount = Number.isFinite(ws.window_count) ? ws.window_count : 0;
        return {
            id: ws.id,
            idx: ws.index ?? ws.idx ?? 0,
            name: ws.name ?? "",
            output: ws.output ?? "",
            is_focused: !!ws.focused,
            is_active: !!ws.active,
            active_window_id: focusedWindow !== "" ? focusedWindow : (windowCount > 0 ? String(ws.id) : null),
            urgent: !!ws.urgent,
            window_count: windowCount,
            raw: ws
        };
    }

    function normalizeWorkspaces(list: var): var {
        if (!Array.isArray(list))
            return [];
        return list.map(ws => root.normalizeWorkspace(ws));
    }

    function workspacesFor(output: string): var {
        return root.workspaces
            .filter(w => w.output === output)
            .sort((a, b) => a.idx - b.idx);
    }

    function focusWorkspace(idx: int, output: string): void {
        // Umbriel switches workspace on the focused output; single-output is the common case.
        if (output !== "" && output !== root.focusedOutput) {
            Quickshell.execDetached(["sh", "-c",
                "name=\"$1\"; idx=\"$2\"; "
                + "cur=$(umbriel outputs --json 2>/dev/null | jq -r '.[] | select(.focused) | .name' | head -n 1); "
                + "if [ -n \"$cur\" ] && [ \"$cur\" != \"$name\" ]; then "
                + "  n=$(umbriel outputs --json 2>/dev/null | jq -r 'length'); "
                + "  i=0; while [ $i -lt \"${n:-0}\" ]; do "
                + "    umbriel msg output-focus-next >/dev/null 2>&1; "
                + "    cur=$(umbriel outputs --json 2>/dev/null | jq -r '.[] | select(.focused) | .name' | head -n 1); "
                + "    [ \"$cur\" = \"$name\" ] && break; i=$((i+1)); "
                + "  done; "
                + "fi; "
                + "umbriel msg workspace-switch --index \"$idx\"",
                "sh", output, String(idx)]);
            return;
        }
        Quickshell.execDetached(["umbriel", "msg", "workspace-switch", "--index", String(idx)]);
    }

    function focusWorkspaceStep(delta: int): void {
        Quickshell.execDetached(["umbriel", "msg",
            delta < 0 ? "workspace-previous" : "workspace-next"]);
    }

    function powerOffMonitors(): void {
        Quickshell.execDetached(["umbriel", "msg", "dpms-off"]);
    }

    function quit(): void {
        Quickshell.execDetached(root.quitCommand);
    }

    function handleLine(line: string): void {
        if (line === "")
            return;
        let ev = null;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            return;
        }
        if (!ev || typeof ev !== "object")
            return;
        root.reconnectDelay = 1000;

        const name = ev.event ?? "";
        const data = ev.data;

        if (name === "workspaces") {
            root.workspaces = root.normalizeWorkspaces(data);
        } else if (name === "windows") {
            if (Array.isArray(data)) {
                root.focusedWindow = data.find(w => w && w.focused) ?? null;
            } else {
                root.refreshFocused();
            }
        } else if (name === "keyboard_layout") {
            if (data && typeof data === "object") {
                root.keyboardLayouts = {
                    names: Array.isArray(data.names) ? data.names : [],
                    currentIdx: Number.isFinite(data.current_index) ? data.current_index : 0
                };
            }
        } else if (name === "outputs") {
            if (Array.isArray(data)) {
                const focused = data.find(o => o && o.focused);
                if (focused && focused.name)
                    root.focusedOutputName = focused.name;
            }
            root.refreshWorkspaces();
        }
    }

    function scheduleReconnect(): void {
        if (!root.active)
            return;
        if (restartTimer.running) {
            restartTimer.restart();
            return;
        }
        restartTimer.interval = root.reconnectDelay;
        restartTimer.restart();
        root.reconnectDelay = Math.min(root.reconnectDelay * 2, 10000);
    }

    function refreshWorkspaces(): void {
        if (wsProc.running)
            root.wsDirty = true;
        else
            wsProc.running = true;
    }

    function refreshKeyboardLayouts(): void {
        if (kbProc.running)
            root.kbDirty = true;
        else
            kbProc.running = true;
    }

    function refreshFocused(): void {
        if (focusProc.running)
            root.focusDirty = true;
        else
            focusProc.running = true;
    }

    function refreshOutputs(): void {
        if (outProc.running)
            root.outDirty = true;
        else
            outProc.running = true;
    }

    Process {
        id: streamProc

        command: ["umbriel", "subscribe", "workspaces,windows,outputs,keyboard_layout"]
        running: root.active

        stdout: SplitParser {
            onRead: line => root.handleLine(line)
        }

        onExited: root.scheduleReconnect()
        onRunningChanged: {
            if (!streamProc.running && !restartTimer.running)
                root.scheduleReconnect();
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        onTriggered: if (root.active) streamProc.running = true
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: {
            if (!streamProc.running && !restartTimer.running)
                root.scheduleReconnect();
        }
    }

    Process {
        id: wsProc

        command: ["umbriel", "workspaces", "--json"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.workspaces = root.normalizeWorkspaces(JSON.parse(text));
                } catch (e) {
                    console.warn("mew.aqua: umbriel workspaces parse failed:", e);
                }
            }
        }

        onExited: {
            if (!root.wsDirty)
                return;
            root.wsDirty = false;
            wsProc.running = true;
        }
    }

    Process {
        id: focusProc

        command: ["umbriel", "focused-window", "--json"]

        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                if (raw === "" || raw === "null") {
                    root.focusedWindow = null;
                    return;
                }
                try {
                    root.focusedWindow = JSON.parse(raw);
                } catch (e) {
                    root.focusedWindow = null;
                }
            }
        }

        onExited: {
            if (!root.focusDirty)
                return;
            root.focusDirty = false;
            focusProc.running = true;
        }
    }

    Process {
        id: kbProc

        command: ["umbriel", "keyboard-layouts", "--json"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kl = JSON.parse(text);
                    root.keyboardLayouts = {
                        names: Array.isArray(kl.names) ? kl.names : [],
                        currentIdx: Number.isFinite(kl.current_index) ? kl.current_index : 0
                    };
                } catch (e) {
                    console.warn("mew.aqua: umbriel keyboard layouts parse failed:", e);
                }
            }
        }

        onExited: {
            if (!root.kbDirty)
                return;
            root.kbDirty = false;
            kbProc.running = true;
        }
    }

    Process {
        id: outProc

        command: ["umbriel", "outputs", "--json"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const outputs = JSON.parse(text);
                    if (!Array.isArray(outputs))
                        return;
                    const focused = outputs.find(o => o && o.focused);
                    if (focused && focused.name)
                        root.focusedOutputName = focused.name;
                } catch (e) {
                    console.warn("mew.aqua: umbriel outputs parse failed:", e);
                }
            }
        }

        onExited: {
            if (!root.outDirty)
                return;
            root.outDirty = false;
            outProc.running = true;
        }
    }

    Component.onCompleted: {
        if (!root.active)
            return;
        root.refreshWorkspaces();
        root.refreshKeyboardLayouts();
        root.refreshFocused();
        root.refreshOutputs();
    }
}
