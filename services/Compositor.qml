pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

// The one place the shell asks "which compositor is this?". SDDM exports
// XDG_CURRENT_DESKTOP from the session's DesktopNames (mango.desktop → mango).
Singleton {
    id: root

    readonly property bool isMango: String(Quickshell.env("XDG_CURRENT_DESKTOP") ?? "")
        .toLowerCase().includes("mango")
    readonly property var backend: root.isMango ? Mango : Niri

    readonly property var workspaces: root.backend.workspaces
    readonly property var keyboardLayouts: root.backend.keyboardLayouts
    readonly property string focusedOutput: root.backend.focusedOutput
    readonly property string currentLayout: root.backend.currentLayout
    readonly property var quitCommand: root.backend.quitCommand
    readonly property bool focusedFullscreen: root.backend.focusedFullscreen ?? false

    function workspacesFor(output: string): var {
        return root.backend.workspacesFor(output);
    }

    function focusWorkspace(idx: int, output: string): void {
        root.backend.focusWorkspace(idx, output);
    }

    function powerOffMonitors(): void {
        root.backend.powerOffMonitors();
    }

    function quit(): void {
        root.backend.quit();
    }
}
