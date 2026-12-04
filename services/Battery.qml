pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.UPower
import QtQuick

// Battery/line-power state for the bar fish.
Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool present: !!root.device && root.device.isPresent
        && root.device.type === UPowerDeviceType.Battery
    readonly property real percent: root.device?.percentage ?? 0
    readonly property bool charging: root.device?.state === UPowerDeviceState.Charging
        || root.device?.state === UPowerDeviceState.PendingCharge
    readonly property bool full: root.device?.state === UPowerDeviceState.FullyCharged
}
