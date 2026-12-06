pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// User-facing shell settings. Runtime state (notifications, launcher counts)
// lives in separate files; this is the source of truth for preferences.
Singleton {
    id: root

    property bool ready: false

    property string themeMode: "night"          // night | day
    property bool motion: true
    property int barHeight: 44
    property bool aiIcons: false                  // icons drawn by IconGen
    property bool pixelIcons: false                // icon copies from PixelIcons
    // Wallpapers per theme: the shell shows the one for Settings.themeMode.
    property string wallpaperNight: ""
    property string wallpaperDay: ""
    property bool dnd: false

    property bool systemTheme: true
    property bool lockEnabled: true
    property int lockTimeout: 300               // seconds
    property int monitorOffTimeout: 450         // seconds
    property bool caffeine: false                 // keep the session awake

    function queueSave(): void {
        if (!root.ready)
            return;
        saveTimer.restart();
    }

    function write(): void {
        if (!root.ready)
            return;
        store.setText(JSON.stringify({
            themeMode: root.themeMode,
            motion: root.motion,
            barHeight: root.barHeight,
            aiIcons: root.aiIcons,
            pixelIcons: root.pixelIcons,
            wallpaperNight: root.wallpaperNight,
            wallpaperDay: root.wallpaperDay,
            dnd: root.dnd,
            systemTheme: root.systemTheme,
            lockEnabled: root.lockEnabled,
            lockTimeout: root.lockTimeout,
            monitorOffTimeout: root.monitorOffTimeout,
            caffeine: root.caffeine
        }, null, 2));
    }

    FileView {
        id: store

        path: Qt.resolvedUrl("../state/settings.json")
        preload: true
        printErrors: false

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (typeof data.themeMode === "string")
                    root.themeMode = data.themeMode;
                if (typeof data.motion === "boolean")
                    root.motion = data.motion;
                if (Number.isFinite(data.barHeight))
                    root.barHeight = Math.max(36, Math.min(64, data.barHeight));
                if (typeof data.aiIcons === "boolean")
                    root.aiIcons = data.aiIcons;
                if (typeof data.pixelIcons === "boolean")
                    root.pixelIcons = data.pixelIcons;
                if (typeof data.wallpaperNight === "string")
                    root.wallpaperNight = data.wallpaperNight;
                if (typeof data.wallpaperDay === "string")
                    root.wallpaperDay = data.wallpaperDay;
                // Older builds kept one wallpaper; use it for both themes.
                if (typeof data.wallpaperPath === "string" && data.wallpaperPath !== "") {
                    if (root.wallpaperNight === "")
                        root.wallpaperNight = data.wallpaperPath;
                    if (root.wallpaperDay === "")
                        root.wallpaperDay = data.wallpaperPath;
                }
                if (typeof data.dnd === "boolean")
                    root.dnd = data.dnd;
                if (typeof data.systemTheme === "boolean")
                    root.systemTheme = data.systemTheme;
                if (typeof data.lockEnabled === "boolean")
                    root.lockEnabled = data.lockEnabled;
                if (Number.isFinite(data.lockTimeout))
                    root.lockTimeout = Math.max(30, Math.min(3600, data.lockTimeout));
                if (Number.isFinite(data.monitorOffTimeout))
                    root.monitorOffTimeout = Math.max(60, Math.min(7200, data.monitorOffTimeout));
                if (typeof data.caffeine === "boolean")
                    root.caffeine = data.caffeine;
            } catch (e) {
                console.warn("mew.aqua: settings parse failed:", e);
            }
            root.ready = true;
        }

        onLoadFailed: {
            root.ready = true;
            root.write();
        }
    }

    Timer {
        id: saveTimer
        interval: 250
        onTriggered: root.write()
    }

    onThemeModeChanged: root.queueSave()
    onMotionChanged: root.queueSave()
    onBarHeightChanged: root.queueSave()
    onAiIconsChanged: root.queueSave()
    onPixelIconsChanged: root.queueSave()
    onWallpaperNightChanged: root.queueSave()
    onWallpaperDayChanged: root.queueSave()
    onDndChanged: root.queueSave()
    onSystemThemeChanged: root.queueSave()
    onLockEnabledChanged: root.queueSave()
    onLockTimeoutChanged: root.queueSave()
    onMonitorOffTimeoutChanged: root.queueSave()
    onCaffeineChanged: root.queueSave()
}
