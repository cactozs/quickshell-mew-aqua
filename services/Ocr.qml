pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Circle-to-search: grabs the focused screen, OcrOverlay picks a rectangle,
// tesseract reads its text and the panel copies or searches it.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp"
    readonly property bool useUmbriel: (Quickshell.env("UMBRIEL_SOCKET") ?? "") !== ""

    property string screen: ""
    property bool active: false        // selection overlay is up
    property bool busy: false          // tesseract is running
    property string shotPath: ""       // full screen png
    property string cropPath: ""       // selected rectangle png
    property string text: ""
    property string error: ""
    property string ocrRaw: ""
    property int polls: 0

    // niri writes the screenshot in a few hundred ms; 30 polls of 100 ms.
    readonly property int maxPolls: 30

    function start(screen: string): void {
        // A second press while the overlay or tesseract is up is a no-op.
        if (root.active || root.busy || pollTimer.running || settleTimer.running)
            return;
        root.screen = screen;
        root.active = false;
        root.busy = false;
        root.text = "";
        root.error = "";
        root.cropPath = "";
        root.polls = 0;
        root.shotPath = root.dir + "/quickshell-ocr-full-" + Date.now() + ".png";
        Quickshell.execDetached(["sh", "-c",
            "rm -f \"$1\"/quickshell-ocr-*.png; "
            + "if [ \"$4\" = umbriel ]; then "
            + "  if [ -n \"$3\" ]; then grim -o \"$3\" \"$2\"; else grim \"$2\"; fi; "
            + "else "
            + "  niri msg action screenshot-screen -d true -p false --path \"$2\"; "
            + "fi",
            "sh", root.dir, root.shotPath, screen, root.useUmbriel ? "umbriel" : "niri"]);
        pollTimer.start();
    }

    function cancel(): void {
        pollTimer.stop();
        settleTimer.stop();
        root.active = false;
        root.busy = false;
        root.error = "";
    }

    // Pixel rectangle inside the full screenshot, from the overlay drag.
    function select(px: int, py: int, pw: int, ph: int): void {
        root.active = false;
        if (pw < 4 || ph < 4) {
            root.cancel();
            return;
        }
        root.busy = true;
        root.error = "";
        root.text = "";
        root.ocrRaw = "";
        root.cropPath = root.dir + "/quickshell-ocr-crop-" + Date.now() + ".png";
        ocrProc.command = ["sh", "-c",
            "magick \"$1\" -crop \"$2\" +repage \"$3\" || exit 1\n"
            + "tesseract \"$3\" stdout -l rus+eng 2>/dev/null || true",
            "sh", root.shotPath, pw + "x" + ph + "+" + px + "+" + py,
            root.cropPath];
        ocrProc.running = true;
    }

    function copyText(): void {
        if (root.text === "")
            return;
        Quickshell.execDetached(["wl-copy", root.text]);
        Panels.closeAll();
    }

    function searchText(): void {
        const q = root.text.trim().replace(/\s+/g, " ").slice(0, 300);
        if (q === "")
            return;
        WebSearch.start(root.screen, q);
    }

    function searchImage(): void {
        if (root.cropPath === "")
            return;
        ImageSearch.start(root.screen, root.cropPath);
    }

    Timer {
        id: pollTimer

        interval: 100
        repeat: true

        onTriggered: {
            if (probe.running)
                return;
            if (root.polls++ >= root.maxPolls) {
                root.cancel();
                return;
            }
            probe.running = true;
        }
    }

    Process {
        id: probe

        command: ["test", "-s", root.shotPath]

        onExited: code => {
            if (code !== 0 || !pollTimer.running)
                return;
            pollTimer.stop();
            settleTimer.restart();
        }
    }

    // Let niri close the file before the overlay reads it as an image.
    Timer {
        id: settleTimer

        interval: 150
        onTriggered: root.active = true
    }

    Process {
        id: ocrProc

        stdout: StdioCollector {
            onStreamFinished: root.ocrRaw = text
        }

        onExited: exitCode => {
            root.busy = false;
            if (exitCode !== 0) {
                root.error = "не смог вырезать область";
            } else {
                root.text = root.ocrRaw.replace(/\f/g, "")
                    .replace(/^\s+/, "").replace(/\s+$/, "");
            }
            Panels.openOcr(root.screen);
        }
    }

}
