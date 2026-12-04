pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Networking
import QtQuick

// Thin wrapper over the NetworkManager backend. The bar only needs "is there
// a connected device"; the quick settings panel will use the full list later.
Singleton {
    id: root

    readonly property var devices: {
        const values = Networking.devices?.values;
        if (!values)
            return [];
        if (Array.isArray(values))
            return values;
        const out = [];
        const count = values.length ?? values.count ?? 0;
        for (let i = 0; i < count; i++)
            out.push(values[i]);
        return out;
    }
    readonly property var connectedDevice: {
        for (const device of root.devices) {
            if (device && device.connected)
                return device;
        }
        return null;
    }
    readonly property bool online: root.connectedDevice !== null
    readonly property bool wifiEnabled: Networking.wifiEnabled

    function setWifiEnabled(value: bool): void {
        Networking.wifiEnabled = value;
    }
}
