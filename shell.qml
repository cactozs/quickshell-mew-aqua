import Quickshell
import QtQuick
import "modules/bar"
import "modules/osd"
import "services"

// mew.aqua — pixel aquarium shell for niri.
ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Variants {
        model: Quickshell.screens

        OsdPill {}
    }

    Component.onCompleted: {
        // Wake lazy singletons used only by IPC or timers.
        Settings.themeMode;
        Niri.workspaces;
        Panels.launcherShown;
    }
}
