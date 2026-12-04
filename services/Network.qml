pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Networking
import QtQuick

// Thin wrapper over the NetworkManager backend. The bar only needs "is there
// a connected device"; the quick settings panel will use the full list later.
Singleton {
    id: root

    readonly property var devices: Networking.devices.values ?? []
    readonly property var connectedDevice: root.devices.find(device => device.connected) ?? null
    readonly property bool online: root.connectedDevice !== null
    readonly property bool wifiEnabled: Networking.wifiEnabled

    function setWifiEnabled(value: bool): void {
        Networking.wifiEnabled = value;
    }
}
