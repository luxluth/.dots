import QtQuick
import Quickshell.Io
import Quickshell.Bluetooth
import "../Assets"

Item {
    id: root
    property list<BluetoothDevice> devices: Bluetooth.devices.values
    property var connected: null
    property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    signal deviceStatusChanged(string icon, string title, string subtitle)

    function updateConnectedDevice() {
        const list = Bluetooth.devices.values;
        root.connected = list.find(d => d.connected) || null;
    }

    Component.onCompleted: updateConnectedDevice()

    // Use this rather than adapter.enabled: BlueZ refuses to power on an adapter that is
    // soft-blocked by rfkill, so the block has to be lifted first.
    function setEnabled(on) {
        enablePending = false;
        unblockTimeout.stop();
        if (!adapter)
            return;
        if (on && adapter.state === BluetoothAdapterState.Blocked) {
            enablePending = true;
            unblockTimeout.restart();
            unblockProc.running = true;
        } else {
            adapter.enabled = on;
        }
    }

    property bool enablePending: false

    function finishEnabling() {
        if (!enablePending || !adapter || adapter.state === BluetoothAdapterState.Blocked)
            return;
        enablePending = false;
        unblockTimeout.stop();
        if (!adapter.enabled)
            adapter.enabled = true;
    }

    Connections {
        target: root.adapter
        function onStateChanged() {
            // Let the adapter settle before asking it to power on
            Qt.callLater(root.finishEnabling);
        }
    }

    Process {
        id: unblockProc
        command: ["rfkill", "unblock", "bluetooth"]
    }

    Timer {
        id: unblockTimeout
        interval: 4000
        onTriggered: {
            root.enablePending = false;
            root.deviceStatusChanged(Icons.bluetoothOff, "Bluetooth Blocked", "Could not lift the rfkill block");
        }
    }

    Instantiator {
        model: Bluetooth.devices

        onObjectAdded: root.updateConnectedDevice()
        onObjectRemoved: root.updateConnectedDevice()

        delegate: Connections {
            target: modelData
            ignoreUnknownSignals: true
            function onConnectedChanged() {
                root.updateConnectedDevice();

                const isConnected = target.connected;
                const title = isConnected ? "Bluetooth Connected" : "Bluetooth Disconnected";
                const name = target.name || target.address || "Unknown Device";
                const icon = isConnected ? Icons.bluetoothConnected : Icons.bluetoothOff;

                root.deviceStatusChanged(icon, title, name);
            }
        }
    }
}
