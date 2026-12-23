import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth

import "../Assets/"
import "../Components/"
import "../Core"

Flickable {
    id: root

    required property Context context
    required property Colors colors
    property bool active: false

    // Opening a tile closes the others and scrolls its list into view
    property Item openBlock: null

    function reveal(block) {
        openBlock = block;
        for (const other of [wifiBlock, bluetoothBlock, vpnBlock]) {
            if (other !== block)
                other.expanded = false;
        }
        revealTime.restart();
    }

    Timer {
        id: revealTime
        interval: 350
    }

    // Follows the list while it grows
    FrameAnimation {
        running: revealTime.running
        onTriggered: {
            const lowest = Math.max(0, root.contentHeight - root.height);
            const goal = Math.min(root.openBlock?.expanded ? root.openBlock.y : root.contentY, lowest);
            root.contentY += (goal - root.contentY) * 0.35;
        }
    }

    Binding {
        target: root.context.vpn
        property: "watching"
        value: root.active
    }

    onActiveChanged: {
        if (!active) {
            root.context.network.setScanning(false);
            if (root.context.blt.adapter) {
                root.context.blt.adapter.discovering = false;
            }
        } else {
            if (wifiBlock.expanded && root.context.network.wifiEnabled) {
                root.context.network.setScanning(true);
            }
            if (bluetoothBlock.expanded && (root.context.blt.adapter?.enabled ?? false)) {
                root.context.blt.adapter.discovering = true;
            }
        }
    }

    anchors.fill: parent
    contentHeight: contentColumn.height
    clip: true

    ColumnLayout {
        id: contentColumn
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 8
        }
        height: Math.max(root.height - 16, implicitHeight)
        spacing: 10

        // Wi-Fi / Ethernet Block
        ColumnLayout {
            id: wifiBlock
            Layout.fillWidth: true
            spacing: 6

            property bool expanded: false

            onExpandedChanged: {
                if (!expanded) {
                    root.context.network.setScanning(false);
                }
                if (expanded || root.openBlock === wifiBlock)
                    root.reveal(expanded ? wifiBlock : null);
            }

            Timer {
                id: wifiScanTimer
                interval: 5000
                running: wifiBlock.expanded && root.context.network.wifiEnabled && root.active
                repeat: true
                triggeredOnStart: true
                onTriggered: {
                    root.context.network.setScanning(false);
                    root.context.network.setScanning(true);
                }
            }

            StateButton {
                id: wifiButton
                title: root.context.network.ethernetConnected ? "Wired" : "Wi-Fi"
                icon: {
                    if (root.context.network.ethernetConnected)
                        return Icons.ethernetPort;
                    if (!root.context.network.wifiEnabled)
                        return Icons.wifiOff;
                    if (!root.context.network.wifiConnected)
                        return Icons.wifiZero;

                    const sig = root.context.network.wifiSignal;
                    if (sig > 75)
                        return Icons.wifiHigh;
                    if (sig > 50)
                        return Icons.wifiMid;
                    if (sig > 25)
                        return Icons.wifiLow;
                    return Icons.wifiZero;
                }
                isActive: root.context.network.ethernetConnected || (root.context.network.wifiEnabled && (root.context.network.wifiConnected || root.context.network.wifiConnecting))
                details: {
                    if (root.context.network.ethernetConnected)
                        return root.context.network.ipv4 || "Connected";
                    if (root.context.network.wifiConnecting)
                        return "Connecting...";
                    return root.context.network.wifiConnected ? root.context.network.wifiSsid : (root.context.network.wifiEnabled ? "Disconnected" : "Disabled");
                }
                expansion: !root.context.network.ethernetConnected
                isExpanded: parent.expanded
                busy: !root.context.network.ethernetConnected && root.context.network.wifiConnecting
                onClicked: root.context.network.toggleWifi()
                onArrowClicked: parent.expanded = !parent.expanded
            }

            // Expanded Networks List
            Rectangle {
                id: networksArea
                Layout.fillWidth: true
                Layout.preferredHeight: parent.expanded && root.context.network.wifiEnabled ? Math.min(250, networksCol.implicitHeight + 16) : 0
                visible: Layout.preferredHeight > 0
                clip: true
                color: root.colors.contrast
                border.color: root.colors.border
                border.width: 1
                radius: root.colors.radiusSmall

                Behavior on Layout.preferredHeight {
                    NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                }

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 8
                    contentWidth: width
                    contentHeight: networksCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height

                    ColumnLayout {
                        id: networksCol
                        width: parent.width
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Available Networks"
                                color: root.colors.fg
                                font {
                                    family: root.colors.fontFamily
                                    pixelSize: 12
                                    bold: true
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: "scanning..."
                                color: root.colors.transparentFg
                                font {
                                    family: root.colors.fontFamily
                                    pixelSize: 10
                                }
                                visible: root.context.network.scanning
                            }
                        }

                        Repeater {
                            model: root.context.network.availableNetworks

                            delegate: ColumnLayout {
                                id: networkDelegate
                                Layout.fillWidth: true
                            
                                property bool isNetworkVisible: networkDelegate.networkItem.signalStrength > 0 || networkDelegate.networkItem.connected
                                visible: isNetworkVisible
                                spacing: isNetworkVisible ? 4 : 0

                                property var networkItem: modelData
                                property bool isSelected: false

                                Item {
                                    id: mainRowItem
                                    Layout.fillWidth: true
                                    implicitHeight: 32

                                    Rectangle {
                                        id: hoverBg
                                        anchors.fill: parent
                                        color: itemMouseArea.containsMouse ? Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.08) : "transparent"
                                        radius: root.colors.radiusSmall
                                        Behavior on color {
                                            ColorAnimation { duration: 150 }
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 10

                                        Item {
                                            width: 16
                                            height: 16

                                            CImage {
                                                id: wifiIcon
                                                anchors.fill: parent
                                                iconSource: {
                                                    const strength = networkDelegate.networkItem.signalStrength;
                                                    if (strength > 0.75) return Icons.wifiHigh;
                                                    if (strength > 0.50) return Icons.wifiMid;
                                                    if (strength > 0.25) return Icons.wifiLow;
                                                    return Icons.wifiZero;
                                                }
                                                visible: !syncIcon.visible
                                            }

                                            LoadingShape {
                                                id: syncIcon
                                                anchors.fill: parent
                                                anchors.margins: -2
                                                color: root.colors.accent
                                                visible: networkDelegate.networkItem.state === ConnectionState.Connecting || networkDelegate.networkItem.stateChanging
                                            }
                                        }

                                        Text {
                                            text: networkDelegate.networkItem.name || "Unknown SSID"
                                            color: networkDelegate.networkItem.connected ? root.colors.accent : root.colors.fg
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            font {
                                                family: root.colors.fontFamily
                                                pixelSize: 13
                                                bold: networkDelegate.networkItem.connected
                                            }
                                        }

                                        CImage {
                                            width: 14; height: 14
                                            iconSource: Icons.lock
                                            visible: networkDelegate.networkItem.security !== WifiSecurityType.Open
                                        }
                                    }

                                    MouseArea {
                                        id: itemMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (networkDelegate.networkItem.connected) {
                                                networkDelegate.networkItem.disconnect();
                                            } else if (networkDelegate.networkItem.known || networkDelegate.networkItem.security === WifiSecurityType.Open) {
                                                networkDelegate.networkItem.connect();
                                            } else {
                                                root.context.passwordPrompt("Enter password for " + (networkDelegate.networkItem.name || "network"), (password) => {
                                                    networkDelegate.networkItem.connectWithPsk(password);
                                                });
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Bluetooth Block
        ColumnLayout {
            id: bluetoothBlock
            Layout.fillWidth: true
            spacing: 6

            property bool expanded: false

            onExpandedChanged: {
                if (!expanded && root.context.blt.adapter) {
                    root.context.blt.adapter.discovering = false;
                }
                if (expanded || root.openBlock === bluetoothBlock)
                    root.reveal(expanded ? bluetoothBlock : null);
            }

            Timer {
                id: bluetoothScanTimer
                interval: 5000
                running: bluetoothBlock.expanded && (root.context.blt.adapter?.enabled ?? false) && root.active
                repeat: true
                triggeredOnStart: true
                onTriggered: {
                    if (root.context.blt.adapter) {
                        root.context.blt.adapter.discovering = false;
                        root.context.blt.adapter.discovering = true;
                    }
                }
            }

            StateButton {
                id: bluetoothButton
                title: "Bluetooth"
                busy: root.context.blt.devices.some(d => d.state === BluetoothDeviceState.Connecting)
                icon: !(root.context.blt.adapter?.enabled ?? false) ? Icons.bluetoothOff : (root.context.blt.connected ? Icons.bluetoothConnected : Icons.bluetoothActive)
                isActive: root.context.blt.adapter?.enabled ?? false
                details: {
                    if (!(root.context.blt.adapter?.enabled ?? false))
                        return "Disabled";
                    if (root.context.blt.connected)
                        return `${root.context.blt.connected.name} ${root.context.blt.connected.batteryAvailable ? (root.context.blt.connected.battery * 100).toFixed(0).toString() + "%" : ""}`;
                    const connectingDev = root.context.blt.devices.find(d => d.state === BluetoothDeviceState.Connecting);
                    if (connectingDev)
                        return `Connecting to ${connectingDev.name || "device"}...`;
                    return "Not Connected";
                }
                expansion: root.context.blt.adapter?.enabled ?? false
                isExpanded: parent.expanded
                onClicked: {
                    if (!root.context.blt.adapter)
                        return;
                    if (root.context.blt.adapter.enabled) {
                        for (const device of root.context.blt.devices) {
                            if (device.connected)
                                device.disconnect();
                        }
                    }
                    root.context.blt.setEnabled(!root.context.blt.adapter.enabled);
                }
                onArrowClicked: {
                    parent.expanded = !parent.expanded;
                }
            }

            // Expanded Devices List
            Rectangle {
                id: bluetoothDevicesArea
                Layout.fillWidth: true
                Layout.preferredHeight: parent.expanded && (root.context.blt.adapter?.enabled ?? false) ? Math.min(250, bluetoothDevicesCol.implicitHeight + 16) : 0
                visible: Layout.preferredHeight > 0
                clip: true
                color: root.colors.contrast
                border.color: root.colors.border
                border.width: 1
                radius: root.colors.radiusSmall

                Behavior on Layout.preferredHeight {
                    NumberAnimation { duration: 200; easing.type: Easing.InOutQuad }
                }

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 8
                    contentWidth: width
                    contentHeight: bluetoothDevicesCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height

                    ColumnLayout {
                        id: bluetoothDevicesCol
                        width: parent.width
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Bluetooth Devices"
                                color: root.colors.fg
                                font {
                                    family: root.colors.fontFamily
                                    pixelSize: 12
                                    bold: true
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: "scanning..."
                                color: root.colors.transparentFg
                                font {
                                    family: root.colors.fontFamily
                                    pixelSize: 10
                                }
                                visible: root.context.blt.adapter?.discovering ?? false
                            }
                        }

                        Repeater {
                            model: root.context.blt.devices

                            delegate: ColumnLayout {
                                id: deviceDelegate
                                Layout.fillWidth: true

                                property var deviceItem: modelData
                                property bool isDeviceVisible: deviceDelegate.deviceItem.name !== ""
                                visible: isDeviceVisible
                                spacing: isDeviceVisible ? 4 : 0

                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: 32

                                    Rectangle {
                                        id: devHoverBg
                                        anchors.fill: parent
                                        color: devMouseArea.containsMouse ? Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.08) : "transparent"
                                        radius: root.colors.radiusSmall
                                        Behavior on color {
                                            ColorAnimation { duration: 150 }
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 10

                                        Item {
                                            width: 16
                                            height: 16

                                            CImage {
                                                id: devIcon
                                                anchors.fill: parent
                                                iconSource: {
                                                    if (deviceDelegate.deviceItem.connected) return Icons.bluetoothConnected;
                                                    return Icons.bluetoothActive;
                                                }
                                                visible: !devSyncIcon.visible
                                            }

                                            LoadingShape {
                                                id: devSyncIcon
                                                anchors.fill: parent
                                                anchors.margins: -2
                                                color: root.colors.accent
                                                visible: deviceDelegate.deviceItem.state === BluetoothDeviceState.Connecting || deviceDelegate.deviceItem.state === BluetoothDeviceState.Disconnecting
                                            }
                                        }

                                        Text {
                                            text: deviceDelegate.deviceItem.name || deviceDelegate.deviceItem.address || "Unknown Device"
                                            color: deviceDelegate.deviceItem.connected ? root.colors.accent : root.colors.fg
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            font {
                                                family: root.colors.fontFamily
                                                pixelSize: 13
                                                bold: deviceDelegate.deviceItem.connected
                                            }
                                        }

                                        Text {
                                            text: deviceDelegate.deviceItem.batteryAvailable ? `${(deviceDelegate.deviceItem.battery * 100).toFixed(0)}%` : ""
                                            color: root.colors.transparentFg
                                            font {
                                                family: root.colors.fontFamily
                                                pixelSize: 11
                                            }
                                            visible: deviceDelegate.deviceItem.batteryAvailable
                                        }
                                    }

                                    MouseArea {
                                        id: devMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (deviceDelegate.deviceItem.connected) {
                                                deviceDelegate.deviceItem.disconnect();
                                            } else {
                                                deviceDelegate.deviceItem.connect();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // VPN Block
        ColumnLayout {
            id: vpnBlock
            Layout.fillWidth: true
            spacing: 6
            visible: root.context.vpn.connections.length > 0

            property bool expanded: false

            onExpandedChanged: {
                if (expanded || root.openBlock === vpnBlock)
                    root.reveal(expanded ? vpnBlock : null);
            }

            // With several VPNs a single on/off would be a guess, so the whole tile opens the list
            StateButton {
                title: "VPN"
                icon: root.context.vpn.connected ? Icons.shieldCheck : Icons.shield
                busy: root.context.vpn.connecting
                isActive: root.context.vpn.connected
                details: root.context.vpn.summary
                isExpanded: vpnBlock.expanded
                onClicked: vpnBlock.expanded = !vpnBlock.expanded
                onArrowClicked: vpnBlock.expanded = !vpnBlock.expanded
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: vpnBlock.expanded ? Math.min(250, vpnList.implicitHeight + 12) : 0
                visible: Layout.preferredHeight > 0
                clip: true
                color: root.colors.contrast
                border.color: root.colors.border
                border.width: 1
                radius: root.colors.radiusSmall

                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.InOutQuad
                    }
                }

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 6
                    contentWidth: width
                    contentHeight: vpnList.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height

                    ColumnLayout {
                        id: vpnList
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.context.vpn.connections

                            delegate: Rectangle {
                                id: vpnRow
                                required property var modelData
                                readonly property bool busy: modelData.state === "connecting"

                                Layout.fillWidth: true
                                implicitHeight: 42
                                radius: root.colors.radiusSmall
                                color: vpnRowMouse.containsMouse ? Qt.alpha(root.colors.fg, 0.08) : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 10

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: vpnRow.modelData.name
                                            color: root.colors.fg
                                            elide: Text.ElideRight
                                            font.family: root.colors.fontFamily
                                            font.pixelSize: 13
                                            font.bold: true
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: vpnRow.modelData.detail
                                            color: vpnRow.modelData.state === "error" ? root.colors.red : root.colors.md3.on_surface_variant
                                            elide: Text.ElideRight
                                            font.family: root.colors.fontFamily
                                            font.pixelSize: 11
                                        }
                                    }

                                    LoadingShape {
                                        implicitWidth: 20
                                        implicitHeight: 20
                                        color: root.colors.accent
                                        visible: vpnRow.busy
                                    }

                                    Toggle {
                                        colors: root.colors
                                        checked: vpnRow.modelData.state === "connected" || vpnRow.modelData.state === "error"
                                        visible: !vpnRow.busy
                                    }
                                }

                                MouseArea {
                                    id: vpnRowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.context.vpn.toggle(vpnRow.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Power Profile Button
        StateButton {
            title: "Power Profile"
            icon: {
                if (root.context.power.profile == 0)
                    return Icons.scale;
                if (root.context.power.profile == 1)
                    return Icons.zap;
                if (root.context.power.profile == 2)
                    return Icons.sproot;
            }
            expansion: false
            isActive: root.context.power.profile > 0
            details: root.context.power.profileToText(root.context.power.profile).replace("-", " ").toUpperCase()
            onClicked: root.context.power.cycle()
        }
    }
}
