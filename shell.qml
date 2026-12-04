import Quickshell
import QtQuick
import "modules/bar"
import "modules/calendar"
import "modules/launcher"
import "modules/osd"
import "modules/powermenu"
import "modules/quicksettings"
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

    Variants {
        model: Quickshell.screens

        Launcher {}
    }

    Variants {
        model: Quickshell.screens

        CalendarPanel {}
    }

    Variants {
        model: Quickshell.screens

        PowerMenu {}
    }

    Variants {
        model: Quickshell.screens

        QuickSettings {}
    }

    Component.onCompleted: {
        // Wake lazy singletons used only by IPC or timers.
        Settings.themeMode;
        Niri.workspaces;
        Panels.launcherShown;
    }
}
