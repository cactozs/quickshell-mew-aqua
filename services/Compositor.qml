pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

// The one place the shell asks "where is the compositor state?".
// Supports Niri and Umbriel; keeps Niri as the default fallback.
Singleton {
    id: root

    readonly property bool useUmbriel: (Quickshell.env("UMBRIEL_SOCKET") ?? "") !== ""
    readonly property bool useNiri: !root.useUmbriel

    readonly property var backend: root.useUmbriel ? Umbriel : Niri

    readonly property var workspaces: root.backend.workspaces
    readonly property var keyboardLayouts: root.backend.keyboardLayouts
    readonly property string focusedOutput: root.backend.focusedOutput
    readonly property string currentLayout: root.backend.currentLayout
    readonly property var quitCommand: root.backend.quitCommand
    readonly property bool focusedFullscreen: root.backend.focusedFullscreen

    function workspacesFor(output: string): var {
        return root.backend.workspacesFor(output);
    }

    function focusWorkspace(idx: int, output: string): void {
        root.backend.focusWorkspace(idx, output);
    }

    // -1 is the previous workspace, +1 the next one.
    function focusWorkspaceStep(delta: int): void {
        root.backend.focusWorkspaceStep(delta);
    }

    function powerOffMonitors(): void {
        root.backend.powerOffMonitors();
    }

    function quit(): void {
        root.backend.quit();
    }
}
