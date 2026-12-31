pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Screenshots: grim freezes one output, ScreenshotOverlay picks the rectangle
// (or the whole screen), the png lands in ~/Pictures/Screenshots and on the
// clipboard, and the OSD confirms it. `qs ipc call screenshot ...` is the only
// way in — the niri keybinds call it.
Singleton {
    id: root

    readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp"
    readonly property string saveDir: (Quickshell.env("HOME") ?? "/tmp") + "/Pictures/Screenshots"

    property string screen: ""
    // region (drag a rectangle) | screen (the whole output)
    property string kind: "region"
    property bool active: false      // the region overlay is up
    property bool busy: false        // grim or the save is running
    property string shotPath: ""     // the frozen screen png
    property string savedPath: ""    // what ended up in ~/Pictures/Screenshots
    property string error: ""

    function start(captureKind: string, screenName: string): void {
        // A second Print while the overlay or the save is up is a no-op.
        if (root.busy)
            return;
        root.kind = captureKind === "screen" ? "screen" : "region";
        root.screen = screenName && screenName !== "" ? screenName : Compositor.focusedOutput;
        root.active = false;
        root.busy = true;
        root.error = "";
        root.savedPath = "";
        root.shotPath = root.runDir + "/quickshell-shot-" + Date.now() + ".png";
        // Wait for grim itself instead of polling the file: a truncated png
        // still passes `magick identify`, and Qt then refuses to decode it.
        grabProc.running = true;
    }

    function cancel(): void {
        root.active = false;
        root.busy = false;
        root.dropTemp();
    }

    // The drag ended in the overlay: a pixel rectangle inside the frozen png.
    function select(px: int, py: int, pw: int, ph: int): void {
        root.active = false;
        if (pw < 4 || ph < 4) {
            root.cancel();
            return;
        }
        root.keep(root.shotPath, pw + "x" + ph + "+" + px + "+" + py);
    }

    // Crop (empty rect = keep the whole shot), save and put it on the
    // clipboard. wl-copy holds the image until something else takes over, so
    // the detached process is fine.
    function keep(path: string, crop: string): void {
        root.busy = true;
        root.error = "";
        root.savedPath = "";
        saveProc.command = ["sh", "-c",
            "mkdir -p \"$2\" || exit 1\n"
            // Same name shape as niri's screenshot-path, so both land in the
            // same folder looking alike.
            + "dst=\"$2/$(date +%Y.%m.%d-%H:%M:%S).png\"\n"
            + "if [ -n \"$3\" ]; then magick \"$1\" -crop \"$3\" +repage \"$dst\" || exit 1\n"
            + "else mv -f \"$1\" \"$dst\" || exit 1; fi\n"
            + "printf '%s' \"$dst\"\n"
            + "wl-copy --type image/png < \"$dst\" || exit 2\n",
            "sh", path, root.saveDir, crop];
        saveProc.running = true;
    }

    function dropTemp(): void {
        if (root.shotPath === "")
            return;
        Quickshell.execDetached(["rm", "-f", root.shotPath]);
        root.shotPath = "";
    }

    function fail(message: string): void {
        root.active = false;
        root.busy = false;
        root.error = message;
        root.dropTemp();
        Osd.show("screenshot", 0, message, root.screen);
    }

    Process {
        id: grabProc

        // One window on the focused output only: the other screens keep
        // whatever they show.
        command: ["sh", "-c",
            "if [ -n \"$2\" ]; then grim -o \"$2\" \"$1\"; else grim \"$1\"; fi",
            "sh", root.shotPath, root.screen]

        onExited: code => {
            if (code !== 0 || root.shotPath === "") {
                root.fail("не смог снять экран");
                return;
            }
            root.busy = false;
            if (root.kind === "screen") {
                root.keep(root.shotPath, "");
                return;
            }
            root.active = true;
        }
    }

    Process {
        id: saveProc

        stdout: StdioCollector {
            onStreamFinished: root.savedPath = text.trim()
        }

        onExited: exitCode => {
            root.busy = false;
            if (root.savedPath === "") {
                root.error = "не смог сохранить";
                Osd.show("screenshot", 0, root.error, root.screen);
            } else {
                // exit 2 = the png is saved, only the clipboard copy failed.
                Osd.show("screenshot", 1, exitCode === 0 ? "сохранён" : "без буфера", root.screen);
            }
            root.dropTemp();
        }
    }

    IpcHandler {
        target: "screenshot"

        function regionOn(screenName: string): void { root.start("region", screenName); }
        function region(): void { root.start("region", Compositor.focusedOutput); }
        function screenOn(screenName: string): void { root.start("screen", screenName); }
        function whole(): void { root.start("screen", Compositor.focusedOutput); }
        function close(): void { root.cancel(); }
        function last(): string { return root.savedPath; }
    }
}
