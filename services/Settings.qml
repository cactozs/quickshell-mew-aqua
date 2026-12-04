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

    property string themeMode: "night"          // night | day | auto
    property bool motion: true
    property int barHeight: 44
    property bool pixelIcons: true
    property bool wallpaper: true
    property bool waterDecor: true
    property bool catDecor: true
    property bool fishDecor: true
    property bool scanlines: false
    property bool sound: false
    property bool dnd: false

    property bool systemTheme: true
    property string systemThemeMode: "night"    // night | day, independent from shell
    property bool lockEnabled: true
    property int lockTimeout: 300               // seconds
    property int monitorOffTimeout: 450         // seconds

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
            pixelIcons: root.pixelIcons,
            wallpaper: root.wallpaper,
            waterDecor: root.waterDecor,
            catDecor: root.catDecor,
            fishDecor: root.fishDecor,
            scanlines: root.scanlines,
            sound: root.sound,
            dnd: root.dnd,
            systemTheme: root.systemTheme,
            systemThemeMode: root.systemThemeMode,
            lockEnabled: root.lockEnabled,
            lockTimeout: root.lockTimeout,
            monitorOffTimeout: root.monitorOffTimeout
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
                if (typeof data.pixelIcons === "boolean")
                    root.pixelIcons = data.pixelIcons;
                if (typeof data.wallpaper === "boolean")
                    root.wallpaper = data.wallpaper;
                if (typeof data.waterDecor === "boolean")
                    root.waterDecor = data.waterDecor;
                if (typeof data.catDecor === "boolean")
                    root.catDecor = data.catDecor;
                if (typeof data.fishDecor === "boolean")
                    root.fishDecor = data.fishDecor;
                if (typeof data.scanlines === "boolean")
                    root.scanlines = data.scanlines;
                if (typeof data.sound === "boolean")
                    root.sound = data.sound;
                if (typeof data.dnd === "boolean")
                    root.dnd = data.dnd;
                if (typeof data.systemTheme === "boolean")
                    root.systemTheme = data.systemTheme;
                if (typeof data.systemThemeMode === "string")
                    root.systemThemeMode = data.systemThemeMode;
                if (typeof data.lockEnabled === "boolean")
                    root.lockEnabled = data.lockEnabled;
                if (Number.isFinite(data.lockTimeout))
                    root.lockTimeout = data.lockTimeout;
                if (Number.isFinite(data.monitorOffTimeout))
                    root.monitorOffTimeout = data.monitorOffTimeout;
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
    onPixelIconsChanged: root.queueSave()
    onWallpaperChanged: root.queueSave()
    onWaterDecorChanged: root.queueSave()
    onCatDecorChanged: root.queueSave()
    onFishDecorChanged: root.queueSave()
    onScanlinesChanged: root.queueSave()
    onSoundChanged: root.queueSave()
    onDndChanged: root.queueSave()
    onSystemThemeChanged: root.queueSave()
    onSystemThemeModeChanged: root.queueSave()
    onLockEnabledChanged: root.queueSave()
    onLockTimeoutChanged: root.queueSave()
    onMonitorOffTimeoutChanged: root.queueSave()
}
