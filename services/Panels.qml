pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Which popup is open on which output. The bar and the niri keybinds both go
// through this singleton, so the IPC contract stays the same as the old
// config: launcher / quicksettings / notifs.
Singleton {
    id: root

    property string launcherScreen: ""
    property string quickSettingsScreen: ""
    property string notificationsScreen: ""
    property string clipboardScreen: ""
    property string calendarScreen: ""
    property string powerMenuScreen: ""
    property string settingsScreen: ""
    property string wallpaperScreen: ""
    // Which theme the open wallpaper picker edits: night | day.
    property string wallpaperMode: ""

    readonly property bool launcherShown: root.launcherScreen !== ""
    readonly property bool quickSettingsShown: root.quickSettingsScreen !== ""
    readonly property bool notificationsShown: root.notificationsScreen !== ""
    readonly property bool clipboardShown: root.clipboardScreen !== ""
    readonly property bool calendarShown: root.calendarScreen !== ""
    readonly property bool powerMenuShown: root.powerMenuScreen !== ""
    readonly property bool settingsShown: root.settingsScreen !== ""
    readonly property bool wallpaperShown: root.wallpaperScreen !== ""

    function closeAll(): void {
        root.launcherScreen = "";
        root.quickSettingsScreen = "";
        root.notificationsScreen = "";
        root.clipboardScreen = "";
        root.calendarScreen = "";
        root.powerMenuScreen = "";
        root.settingsScreen = "";
        root.wallpaperScreen = "";
    }

    function toggleLauncher(screen: string): void {
        const next = root.launcherScreen === screen ? "" : screen;
        root.closeAll();
        root.launcherScreen = next;
    }

    function toggleQuickSettings(screen: string): void {
        const next = root.quickSettingsScreen === screen ? "" : screen;
        root.closeAll();
        root.quickSettingsScreen = next;
    }

    function toggleNotifications(screen: string): void {
        const next = root.notificationsScreen === screen ? "" : screen;
        root.closeAll();
        root.notificationsScreen = next;
    }

    function toggleClipboard(screen: string): void {
        const next = root.clipboardScreen === screen ? "" : screen;
        root.closeAll();
        root.clipboardScreen = next;
    }

    function toggleCalendar(screen: string): void {
        const next = root.calendarScreen === screen ? "" : screen;
        root.closeAll();
        root.calendarScreen = next;
    }

    function togglePowerMenu(screen: string): void {
        const next = root.powerMenuScreen === screen ? "" : screen;
        root.closeAll();
        root.powerMenuScreen = next;
    }

    function toggleSettings(screen: string): void {
        const next = root.settingsScreen === screen ? "" : screen;
        root.closeAll();
        root.settingsScreen = next;
    }

    function toggleWallpaper(screen: string, mode: string): void {
        const next = root.wallpaperScreen === screen ? "" : screen;
        root.closeAll();
        root.wallpaperScreen = next;
        root.wallpaperMode = next === "" ? "" : (mode === "day" || mode === "night" ? mode : Wallpaper.mode);
    }

    IpcHandler {
        target: "launcher"

        function toggleOn(screen: string): void { root.toggleLauncher(screen); }
        function toggle(): void { root.toggleLauncher(Compositor.focusedOutput); }
        function close(): void { root.launcherScreen = ""; }
    }

    IpcHandler {
        target: "quicksettings"

        function toggleOn(screen: string): void { root.toggleQuickSettings(screen); }
        function toggle(): void { root.toggleQuickSettings(Compositor.focusedOutput); }
        function close(): void { root.quickSettingsScreen = ""; }
    }


    IpcHandler {
        target: "calendar"

        function toggleOn(screen: string): void { root.toggleCalendar(screen); }
        function toggle(): void { root.toggleCalendar(Compositor.focusedOutput); }
        function close(): void { root.calendarScreen = ""; }
    }

    IpcHandler {
        target: "notifications"

        function toggleOn(screen: string): void { root.toggleNotifications(screen); }
        function toggle(): void { root.toggleNotifications(Compositor.focusedOutput); }
        function close(): void { root.notificationsScreen = ""; }
    }

    IpcHandler {
        target: "clipboard"

        function toggleOn(screen: string): void { root.toggleClipboard(screen); }
        function toggle(): void { root.toggleClipboard(Compositor.focusedOutput); }
        function close(): void { root.clipboardScreen = ""; }
        function wipe(): void { Clipboard.wipe(); }
    }

    IpcHandler {
        target: "powermenu"

        function toggleOn(screen: string): void { root.togglePowerMenu(screen); }
        function toggle(): void { root.togglePowerMenu(Compositor.focusedOutput); }
        function close(): void { root.powerMenuScreen = ""; }
    }

    IpcHandler {
        target: "settings"

        function toggleOn(screen: string): void { root.toggleSettings(screen); }
        function toggle(): void { root.toggleSettings(Compositor.focusedOutput); }
        function close(): void { root.settingsScreen = ""; }
    }

    IpcHandler {
        target: "wallpaper"

        function toggleOn(screen: string): void { root.toggleWallpaper(screen); }
        function toggle(): void { root.toggleWallpaper(Compositor.focusedOutput); }
        function close(): void { root.wallpaperScreen = ""; }
        function set(path: string): void { Wallpaper.apply(path, Compositor.focusedOutput, ""); }
        function setFor(mode: string, path: string): void { Wallpaper.apply(path, Compositor.focusedOutput, mode); }
    }
}
