pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "../../services"

// Built-in lock screen. `qs ipc call lock lock` locks; only PAM unlocks.
QtObject {
    id: root

    function lock(): void {
        if (sessionLock.locked)
            return;
        if (!Settings.lockEnabled)
            return;
        LockAuth.reset();
        sessionLock.locked = true;
        LockAuth.locked = true;
    }

    property WlSessionLock sessionLock: WlSessionLock {
        id: lock

        reloadableId: "mew-aqua-lock"

        surface: Component {
            WlSessionLockSurface {
                LockSurface {
                    anchors.fill: parent
                }
            }
        }
    }

    property IdleMonitor idleLock: IdleMonitor {
        enabled: Settings.lockEnabled
        timeout: Settings.lockTimeout

        onIsIdleChanged: {
            if (isIdle)
                root.lock();
        }
    }

    property IdleMonitor idleMonitors: IdleMonitor {
        enabled: Settings.lockEnabled
        timeout: Settings.monitorOffTimeout

        onIsIdleChanged: {
            if (isIdle)
                Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"]);
        }
    }

    property Process sleepInhibitor: Process {
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay",
            "--who=quickshell", "--why=Lock screen", "sleep", "infinity"]
        running: true
    }

    property Process sleepWatcher: Process {
        command: ["stdbuf", "-oL", "dbus-monitor", "--system",
            "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]
        running: true

        stdout: SplitParser {
            property bool armed: false

            onRead: line => {
                if (line.includes("member=PrepareForSleep")) {
                    armed = true;
                    return;
                }
                if (!armed)
                    return;
                armed = false;
                if (line.trim() === "boolean true") {
                    root.lock();
                    sleepRelease.start();
                } else {
                    sleepInhibitor.running = true;
                }
            }
        }

        onExited: sleepRestart.restart()
    }

    property Timer sleepRelease: Timer {
        interval: 150
        onTriggered: sleepInhibitor.running = false
    }

    property Timer sleepRestart: Timer {
        interval: 2000
        onTriggered: sleepWatcher.running = true
    }

    property IpcHandler ipc: IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
    }

    property Timer unlockDelay: Timer {
        interval: 200
        onTriggered: {
            sessionLock.locked = false;
            LockAuth.locked = false;
        }
    }

    property Connections auth: Connections {
        target: LockAuth

        function onUnlocked(): void {
            unlockDelay.restart();
        }
    }
}
