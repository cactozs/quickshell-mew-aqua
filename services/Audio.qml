pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Default sink/source state through wpctl. `pactl subscribe` wakes us on any
// audio change, including the niri volume keys that call wpctl directly; the
// actual values come from two coalesced wpctl queries. Deliberately not
// Quickshell.Services.Pipewire: its node events are late on this machine.
Singleton {
    id: root

    property real volume: 0
    property bool muted: false
    property bool micMuted: false
    property bool ready: false

    readonly property int percent: Math.round(root.volume * 100)
    readonly property bool effectiveMuted: root.muted || root.percent === 0

    property bool hasReadSink: false
    property bool hasReadMic: false
    property real lastVolume: -1
    property bool lastMuted: false
    property bool lastMicMuted: false

    property bool volDirty: false
    property bool micDirty: false

    function volumeLabel(): string {
        return root.effectiveMuted ? "mute" : root.percent + "%";
    }

    function setVolume(value: real): void {
        const clamped = Math.max(0, Math.min(1, value));
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@",
            clamped.toFixed(2)]);
    }

    function toggleMute(): void {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function toggleMicMute(): void {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
    }

    function queueVol(): void {
        if (volProc.running)
            root.volDirty = true;
        else
            volProc.running = true;
    }

    function queueMic(): void {
        if (micProc.running)
            root.micDirty = true;
        else
            micProc.running = true;
    }

    function showSinkOsd(): void {
        if (!root.hasReadSink) {
            root.hasReadSink = true;
            root.lastVolume = root.volume;
            root.lastMuted = root.muted;
            root.ready = true;
            return;
        }
        if (root.volume === root.lastVolume && root.muted === root.lastMuted)
            return;
        root.lastVolume = root.volume;
        root.lastMuted = root.muted;
        Osd.show("volume", root.effectiveMuted ? 0 : root.volume, root.volumeLabel());
    }

    function showMicOsd(): void {
        if (!root.hasReadMic) {
            root.hasReadMic = true;
            root.lastMicMuted = root.micMuted;
            return;
        }
        if (root.micMuted === root.lastMicMuted)
            return;
        root.lastMicMuted = root.micMuted;
        Osd.show("mic", root.micMuted ? 0 : 1, root.micMuted ? "mic off" : "mic on");
    }

    // Coalesce pactl's event bursts into one query pair.
    Timer {
        id: coalesce

        interval: 30
        onTriggered: {
            root.queueVol();
            root.queueMic();
        }
    }

    Process {
        id: events

        command: ["stdbuf", "-oL", "pactl", "subscribe"]
        running: true

        stdout: SplitParser {
            onRead: coalesce.restart()
        }

        onExited: retryTimer.restart()
        onRunningChanged: if (!running) retryTimer.restart()
    }

    Timer {
        id: retryTimer

        interval: 2000
        onTriggered: events.running = true
    }

    Process {
        id: volProc

        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    if (line.startsWith("Volume:")) {
                        root.volume = parseFloat(line.slice(8)) || 0;
                        root.muted = line.includes("[MUTED]");
                    }
                }
                root.showSinkOsd();
            }
        }

        onExited: {
            if (!root.volDirty)
                return;
            root.volDirty = false;
            volProc.running = true;
        }
    }

    Process {
        id: micProc

        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]

        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    if (line.startsWith("Volume:"))
                        root.micMuted = line.includes("[MUTED]");
                }
                root.showMicOsd();
            }
        }

        onExited: {
            if (!root.micDirty)
                return;
            root.micDirty = false;
            micProc.running = true;
        }
    }

    Component.onCompleted: coalesce.restart()
}
