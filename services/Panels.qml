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

    readonly property bool launcherShown: root.launcherScreen !== ""
    readonly property bool quickSettingsShown: root.quickSettingsScreen !== ""
    readonly property bool notificationsShown: root.notificationsScreen !== ""

    function closeAll(): void {
        root.launcherScreen = "";
        root.quickSettingsScreen = "";
        root.notificationsScreen = "";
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

    IpcHandler {
        target: "launcher"

        function toggleOn(screen: string): void { root.toggleLauncher(screen); }
        function toggle(): void { root.toggleLauncher(Niri.focusedOutput); }
        function close(): void { root.launcherScreen = ""; }
    }

    IpcHandler {
        target: "quicksettings"

        function toggleOn(screen: string): void { root.toggleQuickSettings(screen); }
        function toggle(): void { root.toggleQuickSettings(Niri.focusedOutput); }
        function close(): void { root.quickSettingsScreen = ""; }
    }

    IpcHandler {
        target: "notifs"

        function toggleOn(screen: string): void { root.toggleNotifications(screen); }
        function toggle(): void { root.toggleNotifications(Niri.focusedOutput); }
        function close(): void { root.notificationsScreen = ""; }
    }
}
