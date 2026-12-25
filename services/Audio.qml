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
    property real micVolume: 0
    property bool micMuted: false
    property bool hasMic: false
    property bool ready: false

    readonly property int percent: Math.round(root.volume * 100)
    readonly property int micPercent: Math.round(root.micVolume * 100)
    readonly property bool effectiveMuted: root.muted || root.percent === 0
    readonly property bool effectiveMicMuted: root.micMuted || root.micPercent === 0

    property bool hasReadSink: false
    property bool hasReadMic: false
    property real lastVolume: -1
    property bool lastMuted: false
    property real lastMicVolume: -1
    property bool lastMicMuted: false

    property bool volDirty: false
    property bool micDirty: false

    // Devices for the settings page. List entries are { name, description,
    // isDefault }, fished out of `pactl -f json`.
    property var sinks: []
    property var sources: []
    property string defaultSink: ""
    property string defaultSource: ""
    property bool devicesRead: false
    property bool devicesDirty: false
    property bool restored: false
    property bool warnedPactl: false
    property int emptyReads: 0

    function volumeLabel(): string {
        return root.effectiveMuted ? "mute" : root.percent + "%";
    }

    function setVolume(value: real): void {
        const clamped = Math.max(0, Math.min(1, value));
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@",
            clamped.toFixed(2)]);
        // Turning the level up while muted should be audible, not silent:
        // same as the hardware keys on every desktop.
        if (root.muted && clamped > 0)
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
    }

    function toggleMute(): void {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function toggleMicMute(): void {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
    }

    function setMicVolume(value: real): void {
        const clamped = Math.max(0, Math.min(1, value));
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@",
            clamped.toFixed(2)]);
        // Raising a muted microphone should make it audible again, same as
        // the sink slider does.
        if (root.micMuted && clamped > 0)
            Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "0"]);
    }

    function micLabel(): string {
        if (root.micMuted || root.micPercent === 0)
            return "mic off";
        return "mic " + root.micPercent + "%";
    }

    function setMuted(value: bool): void {
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@",
            value ? "1" : "0"]);
    }

    function changeVolume(delta: real): void {
        root.setVolume(root.volume + delta);
    }

    // pactl answers with an error line, not JSON, until pipewire-pulse accepts
    // connections, and the shell can start before it. An empty list is not
    // worth a warning every reload; it just retries for a while.
    function parseJsonList(raw: string): var {
        const body = String(raw ?? "").trim();
        if (body === "")
            return [];
        try {
            const parsed = JSON.parse(body);
            return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            if (!root.warnedPactl)
                console.warn("mew.aqua: cannot parse pactl devices:", e, "raw:", body.slice(0, 120));
            root.warnedPactl = true;
            return [];
        }
    }

    function refreshDevices(): void {
        if (devProc.running) {
            root.devicesDirty = true;
            return;
        }
        devProc.running = true;
    }

    function deviceExists(list: var, name: string): bool {
        for (const device of list) {
            if (device.name === name)
                return true;
        }
        return false;
    }

    function setDefaultSink(name: string): void {
        Settings.audioSink = name;
        Quickshell.execDetached(["pactl", "set-default-sink", name]);
        devRefresh.restart();
    }

    function setDefaultSource(name: string): void {
        Settings.audioSource = name;
        Quickshell.execDetached(["pactl", "set-default-source", name]);
        devRefresh.restart();
    }

    // The shell owns the default device: a saved pick that is present wins over
    // whatever PipeWire restored, once per shell start.
    function restoreDefaults(): void {
        root.restored = true;
        if (Settings.audioSink !== "" && Settings.audioSink !== root.defaultSink
                && root.deviceExists(root.sinks, Settings.audioSink))
            Quickshell.execDetached(["pactl", "set-default-sink", Settings.audioSink]);
        if (Settings.audioSource !== "" && Settings.audioSource !== root.defaultSource
                && root.deviceExists(root.sources, Settings.audioSource))
            Quickshell.execDetached(["pactl", "set-default-source", Settings.audioSource]);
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
            root.lastMicVolume = root.micVolume;
            root.lastMicMuted = root.micMuted;
            return;
        }
        if (root.micVolume === root.lastMicVolume && root.micMuted === root.lastMicMuted)
            return;
        root.lastMicVolume = root.micVolume;
        root.lastMicMuted = root.micMuted;
        Osd.show("mic", root.micMuted ? 0 : root.micVolume, root.micLabel());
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

    // A reload drops our child, but this pactl only notices the closed pipe
    // when it next writes, i.e. on an audio event. Left alone they pile up
    // across reloads until pipewire-pulse runs out of client slots and starts
    // answering "Connection failure" to everything. Orphans (parent 1) can be
    // swept on the way up; our own child always has the shell as its parent.
    Process {
        id: staleCleanup

        command: ["pkill", "-P", "1", "-f", "pactl subscribe"]
        running: true

        onExited: events.running = true
    }

    Process {
        id: events

        command: ["stdbuf", "-oL", "pactl", "subscribe"]
        running: false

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

    Timer {
        id: devRefresh

        interval: 200
        onTriggered: root.refreshDevices()
    }

    Process {
        id: devProc

        command: ["sh", "-c",
            "pactl -f json list sinks; echo @@; pactl -f json list sources; "
            + "echo @@; pactl get-default-sink; pactl get-default-source"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("@@");
                const sinks = root.parseJsonList(parts[0]);
                const sources = root.parseJsonList(parts[1]);
                if (sinks.length === 0 && sources.length === 0) {
                    if (root.emptyReads < 10) {
                        root.emptyReads += 1;
                        devRefresh.restart();
                    }
                    return;
                }
                root.emptyReads = 0;
                const defaults = String(parts[2] ?? "").trim().split("\n");
                root.defaultSink = defaults[0] ?? "";
                root.defaultSource = defaults[1] ?? "";
                root.sinks = sinks.map(d => ({
                    name: String(d.name ?? ""),
                    description: String(d.description ?? d.name ?? ""),
                    isDefault: d.name === root.defaultSink
                }));
                // Sink monitors are sources too; they are not microphones.
                root.sources = sources.filter(d => !String(d.name ?? "").endsWith(".monitor"))
                    .map(d => ({
                        name: String(d.name ?? ""),
                        description: String(d.description ?? d.name ?? ""),
                        isDefault: d.name === root.defaultSource
                    }));
                const first = !root.devicesRead;
                root.devicesRead = true;
                if (first && !root.restored)
                    root.restoreDefaults();
            }
        }

        onExited: {
            if (!root.devicesDirty)
                return;
            root.devicesDirty = false;
            devProc.running = true;
        }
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
                    if (line.startsWith("Volume:")) {
                        root.micVolume = parseFloat(line.slice(8)) || 0;
                        root.micMuted = line.includes("[MUTED]");
                        root.hasMic = true;
                    }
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

    Component.onCompleted: {
        coalesce.restart();
        root.refreshDevices();
    }

    IpcHandler {
        target: "audio"

        function toggleMute(): void { root.toggleMute(); }
        function mute(): void { root.setMuted(true); }
        function unmute(): void { root.setMuted(false); }
        function toggleMic(): void { root.toggleMicMute(); }
        function volumeUp(): void { root.changeVolume(0.05); }
        function volumeDown(): void { root.changeVolume(-0.05); }
        function setVolumePercent(percent: int): void { root.setVolume(percent / 100); }
        function status(): string { return root.volumeLabel(); }
    }
}
