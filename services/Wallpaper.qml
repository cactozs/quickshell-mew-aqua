pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Wallpaper directory + awww (the layer-shell wallpaper daemon). The shell no
// longer paints a wallpaper itself: it only tells awww which image to show.
Singleton {
    id: root

    readonly property string directory: {
        const home = Quickshell.env("HOME") ?? "";
        return home + "/Pictures/Wallpapers";
    }

    // Newest applied wallpaper. Kept in settings so a fresh awww-daemon gets
    // the same picture after a reboot.
    property string current: ""

    property var files: []
    property bool scanning: false
    property bool started: false

    readonly property string currentName: root.current.split("/").pop()

    function isImage(path: string): bool {
        return /\.(jpe?g|png|webp|bmp|gif)$/i.test(path);
    }

    function scan(): void {
        if (listProc.running)
            return;
        root.scanning = true;
        pending = [];
        listProc.running = true;
    }

    // Apply to one output, or to every output when output is empty or unknown.
    function apply(path: string, output: string): void {
        if (path === "" || !root.isImage(path))
            return;
        const args = ["awww", "img",
            "--transition-type", "grow",
            "--transition-duration", "1",
            "--transition-pos", "center"];
        let known = false;
        for (let i = 0; i < Quickshell.screens.length; i++) {
            if (Quickshell.screens[i].name === output)
                known = true;
        }
        if (output !== "" && known)
            args.push("--outputs", output);
        args.push(path);
        Quickshell.execDetached(args);
        root.current = path;
        Settings.wallpaperPath = path;
        // The shell owns the wallpaper (per-output, its own transition), so
        // matugen only regenerates the palette — see services/Matugen.qml.
        Matugen.applyImage(path);
    }

    function openPanel(): void {
        Panels.toggleWallpaper(Compositor.focusedOutput);
    }

    function boot(): void {
        if (root.started)
            return;
        root.started = true;
        root.scan();
        queryProc.running = true;
    }

    // Accumulates find output until the process exits.
    property var pending: []

    Process {
        id: listProc

        command: ["find", root.directory, "-type", "f",
            "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png",
            "-o", "-iname", "*.webp", "-o", "-iname", "*.bmp", "-o", "-iname", "*.gif", ")"]

        stdout: SplitParser {
            onRead: line => {
                if (line !== "")
                    root.pending.push(line);
            }
        }

        onExited: {
            root.pending.sort((a, b) => a.localeCompare(b));
            root.files = root.pending;
            root.pending = [];
            root.scanning = false;
        }
    }

    // awww remembers what it displays; adopt it when settings have nothing yet.
    Process {
        id: queryProc

        command: ["awww", "query"]

        stdout: SplitParser {
            onRead: line => {
                const match = line.match(/currently displaying: image: (.+)$/);
                if (!match)
                    return;
                const shown = match[1].trim();
                if (root.current === "" && shown !== "") {
                    root.current = shown;
                    if (Settings.wallpaperPath === "")
                        Settings.wallpaperPath = shown;
                }
            }
        }
    }

    Connections {
        target: Settings

        function onWallpaperPathChanged(): void {
            if (Settings.wallpaperPath === "" || Settings.wallpaperPath === root.current)
                return;
            root.current = Settings.wallpaperPath;
            root.apply(root.current, "");
        }
    }
}
