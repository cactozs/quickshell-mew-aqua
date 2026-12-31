pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import "components"
import "modules/bar"
import "modules/calendar"
import "modules/clipboard"
import "modules/launcher"
import "modules/lock"
import "modules/notifs"
import "modules/ocr"
import "modules/osd"
import "modules/powermenu"
import "modules/quicksettings"
import "modules/screenshot"
import "modules/settings"
import "modules/wallpaper"
import "modules/widgets"
import "services"

// mew.aqua — pixel aquarium shell for niri.
ShellRoot {
    // Popups stay unloaded until the first time they open, then keep their
    // objects alive so the second open is instant, and drop them again a
    // minute after the last close so a tour of every panel does not leave
    // them all resident. Loading every panel at boot cost ~20 MB of RSS for
    // windows nobody had asked for yet.
    component Lazy: LazyLoader {
        id: lazy

        property bool shown: false
        property bool warmed: false

        // LazyLoader's default property is the component itself, so the timer
        // has to hang off a property instead of being a plain child.
        property Timer unload: Timer {
            interval: 60000
            onTriggered: lazy.warmed = false
        }

        active: lazy.warmed || lazy.shown
        onShownChanged: {
            if (shown) {
                lazy.warmed = true;
                lazy.unload.stop();
            } else {
                lazy.unload.restart();
            }
        }
    }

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

        Lazy {
            id: launcherLoader

            required property ShellScreen modelData
            shown: Panels.launcherShown

            Launcher { modelData: launcherLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: calendarLoader

            required property ShellScreen modelData
            shown: Panels.calendarShown

            CalendarPanel { modelData: calendarLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: powerMenuLoader

            required property ShellScreen modelData
            shown: Panels.powerMenuShown

            PowerMenu { modelData: powerMenuLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: quickSettingsLoader

            required property ShellScreen modelData
            shown: Panels.quickSettingsShown

            QuickSettings { modelData: quickSettingsLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: notifCenterLoader

            required property ShellScreen modelData
            shown: Panels.notificationsShown

            NotifCenter { modelData: notifCenterLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: clipboardLoader

            required property ShellScreen modelData
            shown: Panels.clipboardShown

            ClipboardPanel { modelData: clipboardLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: screenshotOverlayLoader

            required property ShellScreen modelData
            shown: Screenshot.active

            ScreenshotOverlay { modelData: screenshotOverlayLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: ocrOverlayLoader

            required property ShellScreen modelData
            shown: Ocr.active

            OcrOverlay { modelData: ocrOverlayLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: ocrPanelLoader

            required property ShellScreen modelData
            shown: Ocr.active

            OcrPanel { modelData: ocrPanelLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: searchResultsLoader

            required property ShellScreen modelData
            shown: Panels.searchShown

            SearchResults { modelData: searchResultsLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: settingsLoader

            required property ShellScreen modelData
            shown: Panels.settingsShown

            SettingsApp { modelData: settingsLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        Lazy {
            id: wallpaperPickerLoader

            required property ShellScreen modelData
            shown: Panels.wallpaperShown

            WallpaperPicker { modelData: wallpaperPickerLoader.modelData }
        }
    }

    Variants {
        model: Quickshell.screens

        WallpaperDrop {}
    }

    Variants {
        model: Quickshell.screens

        WidgetLayer {}
    }

    NotifToasts {}

    IdleKeeper {}

    LockScreen {}

    // The wallpaper decides the palette, so a fresh start without
    // style/Colors.json regenerates it once awww reports the current image.
    Connections {
        target: Wallpaper

        function onCurrentChanged(): void {
            Matugen.sync(Wallpaper.current);
        }
    }

    Component.onCompleted: {
        // Wake lazy singletons used only by IPC or timers.
        Settings.themeMode;
        AutoTheme.enabled;
        Compositor.workspaces;
        Caffeine.enabled;
        Panels.launcherShown;
        Notifs.unread;
        Wallpaper.boot();
        SystemTheme.applyAll();
        Matugen.sync(Wallpaper.current);
        // New singletons that only show up through bindings inside panels.
        Screenshot.kind;
        DesktopWidgets.shown;
        Media.title;
        BluetoothState.enabled;
        PowerProfile.current;
    }
}
