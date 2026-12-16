pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// power-profiles-daemon: performance / balanced / power-saver. The daemon has
// no change signal to subscribe to, so the current profile is re-read every
// few seconds — `powerprofilesctl get` is one cheap call.
Singleton {
    id: root

    readonly property var profiles: ["performance", "balanced", "power-saver"]
    property string current: ""
    property bool available: false
    property bool dirty: false

    function label(name: string): string {
        switch (name) {
        case "performance": return "производительность";
        case "power-saver": return "энергосбережение";
        case "balanced": return "баланс";
        default: return name;
        }
    }

    function shortLabel(name: string): string {
        switch (name) {
        case "performance": return "макс";
        case "power-saver": return "эконом";
        case "balanced": return "баланс";
        default: return name;
        }
    }

    function refresh(): void {
        if (getProc.running) {
            root.dirty = true;
            return;
        }
        getProc.running = true;
    }

    function setProfile(name: string): void {
        if (!root.available || !root.profiles.includes(name) || name === root.current)
            return;
        Quickshell.execDetached(["powerprofilesctl", "set", name]);
        root.current = name;
        Osd.show("profile", 1, root.label(name));
        settle.restart();
    }

    function cycle(): void {
        if (!root.available)
            return;
        const at = root.profiles.indexOf(root.current);
        root.setProfile(root.profiles[(at + 1) % root.profiles.length]);
    }

    Process {
        id: getProc

        command: ["powerprofilesctl", "get"]

        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.trim();
                if (root.profiles.includes(value)) {
                    root.available = true;
                    root.current = value;
                } else {
                    root.available = false;
                    root.current = "";
                }
            }
        }

        onExited: {
            if (!root.dirty)
                return;
            root.dirty = false;
            getProc.running = true;
        }
    }

    Timer {
        id: settle
        interval: 400
        onTriggered: root.refresh()
    }

    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()

    IpcHandler {
        target: "powerprofile"

        function set(name: string): void { root.setProfile(name); }
        function cycle(): void { root.cycle(); }
        function status(): string { return root.available ? root.current : "none"; }
    }
}
