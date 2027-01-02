pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Services.SystemTray
import Quickshell.Widgets

import "../Components"
import "../Assets"
import "../Core"

PanelWindow {
    id: root

    required property Context context
    required property Colors colors
    required property PanelWindow cc

    anchors.top: true
    anchors.left: true
    anchors.right: true
    // On Pattern, with room to float in the overview. Windows only leave space for the bar.
    implicitHeight: root.isHyprland ? 40 : 60
    exclusiveZone: root.isHyprland ? 40 : 30
    color: "transparent"
    mask: Region {
        item: root.isHyprland ? barMouseArea : bar
    }

    // In Pattern's overview the bar becomes a pill about the chosen workspace, as far as
    // the overview is open
    readonly property var overview: root.context.compositor.overview
    readonly property real pill: overview.progress
    // The usual contents are gone before those of the pill appear
    readonly property real usualOpacity: Math.max(0, 1 - pill * 2.5)
    readonly property real pillOpacity: Math.max(0, pill * 2.5 - 1.5)

    function between(from, to) {
        return from + (to - from) * pill;
    }

    property alias ccBtn: batItem
    property bool hasWindows: root.context.compositor.hasWindows
    property bool isHovered: barMouseArea.containsMouse
    property bool isHyprland: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase() === "hyprland"
    property bool shouldShowFull: !isHyprland || hasWindows || isHovered || cc.visible || trayContextMenu.visible || dotsMouse.containsMouse
    property bool showFull: shouldShowFull

    onShouldShowFullChanged: {
        if (shouldShowFull) {
            cooloffTimer.stop();
            showFull = true;
        } else {
            cooloffTimer.restart();
        }
    }

    Timer {
        id: cooloffTimer
        interval: 2000 // 2 seconds cooloff before entering zen mode
        repeat: false
        onTriggered: showFull = false
    }

    MouseArea {
        id: barMouseArea
        anchors.fill: parent
        hoverEnabled: true
    }

    Rectangle {
        id: bar

        // Even, so that the clock does not move by half a pixel
        width: root.isHyprland ? root.width - 20 : Math.round(root.between(root.width, pillContent.fullWidth) / 2) * 2
        height: root.isHyprland ? root.height - 10 : Math.round(root.between(30, 40))
        x: (root.width - width) / 2
        y: root.isHyprland ? 5 : Math.round(root.between(0, 12))
        color: root.isHyprland ? (showFull ? root.colors.transparentBg : "transparent") : root.colors.bg
        border.width: root.isHyprland ? (showFull ? 2 : 0) : (root.pill > 0 ? 1 : 0)
        border.color: root.isHyprland ? root.colors.muted : Qt.alpha(root.colors.muted, root.pill)
        radius: root.isHyprland ? root.colors.radiusMedium : root.between(0, height / 2)
        Behavior on color {
            ColorAnimation {
                duration: 250
            }
        }
        Behavior on border.width {
            enabled: root.isHyprland
            NumberAnimation {
                duration: 250
            }
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: -4 * (1 - root.pill)
            anchors.rightMargin: 4 * (1 - root.pill)

            //// LEFT
            RowLayout {
                opacity: showFull ? root.usualOpacity : 0.0
                visible: opacity > 0
                Behavior on opacity {
                    enabled: root.isHyprland
                    NumberAnimation {
                        duration: 250
                    }
                }
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 15

                ColumnLayout {
                    // Pulls the two lines together: the font leaves a gap between them
                    spacing: -4

                    // Title
                    Text {
                        text: root.context.compositor.focused[1]
                        color: root.colors.fg

                        font {
                            family: root.colors.fontFamily
                            pixelSize: 13
                            bold: true
                        }

                        Layout.maximumWidth: 600
                        elide: Text.ElideRight
                    }

                    // Class
                    Text {
                        text: root.context.compositor.focused[0]
                        color: root.colors.transparentFg

                        font {
                            family: root.colors.fontFamily
                            pixelSize: 11
                            bold: true
                        }
                        // May never occures
                        Layout.maximumWidth: 300
                        elide: Text.ElideRight
                    }
                }
            }

            //// CENTER
            RowLayout {
                anchors.centerIn: parent
                spacing: 10

                // Date
                Rectangle {
                    id: dateWrapper
                    color: "transparent"
                    radius: root.colors.radiusSmall
                    implicitWidth: date.contentWidth + 16
                    Behavior on implicitWidth {
                        NumberAnimation {
                            duration: 250
                        }
                    }
                    implicitHeight: 24

                    scale: dateMouse.containsPress ? 0.98 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: 100
                        }
                    }
                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    Text {
                        id: date

                        property bool isTime: true

                        text: isTime ? root.context.time : root.context.date
                        anchors.centerIn: parent
                        color: showFull ? root.colors.fg : root.colors.clockZen

                        // Dark in both themes, because the text on the wallpaper is always white
                        style: showFull ? Text.Normal : Text.Outline
                        styleColor: "#99000000"

                        font {
                            family: root.colors.fontFamily
                            features: root.colors.fixedDigits
                            pixelSize: 14
                            bold: true
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: 250
                            }
                        }
                    }
                    DropShadow {
                        anchors.fill: date
                        source: date
                        horizontalOffset: 0
                        verticalOffset: 1
                        radius: 6.0
                        samples: 13
                        color: "#E6000000"
                        transparentBorder: true
                        visible: !showFull
                    }

                    MouseArea {
                        id: dateMouse
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: date.isTime = !date.isTime
                    }
                }
            }

            // Outside the row, so that the clock stays centered. Also visible in zen mode.
            PrivacyDots {
                id: privacyDots
                anchors.left: parent.horizontalCenter
                anchors.leftMargin: dateWrapper.width / 2
                anchors.verticalCenter: parent.verticalCenter
                sensors: root.context.privacy.sensors

                Tip {
                    rootWindow: root
                    targetItem: privacyDots
                    watcher: dotsMouse
                    text: root.context.privacy.summary
                }
            }

            MouseArea {
                id: dotsMouse
                anchors.centerIn: privacyDots
                width: privacyDots.width
                height: 24
                hoverEnabled: true
            }

            //// THE CHOSEN WORKSPACE, on both sides of the clock
            Item {
                id: pillContent
                anchors.fill: parent
                opacity: root.pillOpacity
                visible: opacity > 0

                readonly property var windows: root.overview.windows
                readonly property int shownIcons: 5
                readonly property real side: Math.max(chosenRow.implicitWidth, chosenText.width + privacyDots.width)
                property real fullWidth: dateWrapper.width + 2 * (side + 26)
                Behavior on fullWidth {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }

                RowLayout {
                    id: chosenRow
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Text {
                        text: root.overview.number || "+"
                        color: root.colors.fg
                        font {
                            family: root.colors.fontFamily
                            features: root.colors.fixedDigits
                            pixelSize: 14
                            bold: true
                        }
                    }

                    Repeater {
                        model: pillContent.windows.slice(0, pillContent.shownIcons)

                        delegate: IconImage {
                            required property var modelData
                            implicitSize: 18
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData.app_id)?.icon ?? modelData.app_id, "application-x-executable")
                        }
                    }
                }

                Text {
                    id: chosenText
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 180)
                    elide: Text.ElideRight
                    text: {
                        const windows = pillContent.windows;
                        if (root.overview.chosen === null)
                            return "New workspace";
                        if (windows.length === 0)
                            return "Empty";
                        return windows.length === 1 ? (windows[0].title || windows[0].app_id) : `${windows.length} windows`;
                    }
                    color: root.colors.transparentFg
                    font {
                        family: root.colors.fontFamily
                        pixelSize: 13
                        bold: true
                    }
                }
            }

            //// RIGHT
            RowLayout {
                id: rightSection
                opacity: (showFull || root.context.power.batteryLow) ? root.usualOpacity : 0.0
                visible: opacity > 0
                Behavior on opacity {
                    enabled: root.isHyprland
                    NumberAnimation {
                        duration: 250
                    }
                }
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                // Tray
                RowLayout {
                    id: trayRoot
                    visible: showFull

                    property int iconSize: 16
                    property var pinnedApps: []
                    property var blacklist: []
                    property bool hidePassive: false
                    // Symbolic icons drawn as black lines on white shapes: one flat color would
                    // turn them into a blob, so these keep two tones
                    property var twoTone: ["shelly"]
                    property var colors: root.colors

                    property var visibleItems: {
                        var items = SystemTray.items.values || [];
                        return items.filter(item => {
                            if (blacklist.some(name => {
                                return item.id.toLowerCase().includes(name.toLowerCase());
                            }))
                                return false;

                            if (hidePassive && item.status === SystemTrayStatus.Passive)
                                return false;

                            return true;
                        });
                    }

                    spacing: 6

                    Repeater {
                        model: trayRoot.visibleItems

                        delegate: Rectangle {
                            id: trayItemWrapper

                            required property var modelData

                            Layout.preferredWidth: trayRoot.iconSize + 8
                            Layout.preferredHeight: trayRoot.iconSize + 8

                            radius: root.colors.radiusSmall
                            color: itemMouse.containsMouse ? Qt.rgba(root.colors.accent.r, root.colors.accent.g, root.colors.accent.b, 0.15) : "transparent"

                            Image {
                                id: trayIcon

                                anchors.centerIn: parent
                                width: trayRoot.iconSize
                                height: trayRoot.iconSize
                                source: trayItemWrapper.modelData.icon
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                visible: status === Image.Ready || status === Image.Loading

                                readonly property bool isSymbolic: {
                                    const src = (trayItemWrapper.modelData.icon || "").toLowerCase();
                                    return src.includes("symbolic") || src.includes("keyboard") || src.includes("fcitx");
                                }

                                readonly property bool isTwoTone: isSymbolic && trayRoot.twoTone.some(name => trayItemWrapper.modelData.icon.toLowerCase().includes(name))
                                readonly property color tint: itemMouse.containsMouse ? root.colors.accent : root.colors.fg

                                // Drawn at twice the size and scaled down, or thin lines break up
                                sourceSize: isTwoTone ? Qt.size(width * 2, height * 2) : undefined
                                mipmap: isTwoTone

                                layer.enabled: isSymbolic
                                layer.effect: isTwoTone ? twoToneEffect : flatEffect

                                Component {
                                    id: flatEffect
                                    ColorOverlay {
                                        color: trayIcon.tint
                                    }
                                }

                                // Black becomes the tint, white becomes the bar's own color
                                Component {
                                    id: twoToneEffect
                                    LevelAdjust {
                                        minimumOutput: Qt.alpha(trayIcon.tint, 0)
                                        maximumOutput: Qt.alpha(root.colors.bg, 1)
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: trayIcon.status === Image.Error ? "?" : ""
                                color: root.colors.muted
                                font.pixelSize: 10
                                visible: trayIcon.status === Image.Error
                            }

                            MouseArea {
                                id: itemMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: mouse => {
                                    const pos = trayItemWrapper.mapToGlobal(0, 0);

                                    const toggleMenu = () => {
                                        const menu = trayItemWrapper.modelData.menu;
                                        if (trayContextMenu.visible && trayContextMenu.activeHandle === menu) {
                                            trayContextMenu.close();
                                        } else {
                                            const appTitle = trayItemWrapper.modelData.title || trayItemWrapper.modelData.id || "";
                                            const appIcon = trayItemWrapper.modelData.icon || "";
                                            trayContextMenu.open(menu, pos.x, pos.y + trayItemWrapper.height + 8, trayItemWrapper.width, appTitle, appIcon);
                                        }
                                    };

                                    if (mouse.button === Qt.LeftButton) {
                                        if (trayItemWrapper.modelData.onlyMenu && trayItemWrapper.modelData.hasMenu && trayItemWrapper.modelData.menu) {
                                            toggleMenu();
                                        } else {
                                            trayItemWrapper.modelData.activate();
                                        }
                                    } else if (mouse.button === Qt.MiddleButton) {
                                        trayItemWrapper.modelData.secondaryActivate();
                                    } else if (mouse.button === Qt.RightButton) {
                                        if (trayItemWrapper.modelData.hasMenu && trayItemWrapper.modelData.menu) {
                                            toggleMenu();
                                        }
                                    }
                                }
                            }
                            Tip {
                                rootWindow: root
                                watcher: itemMouse
                                targetItem: trayItemWrapper
                                text: trayItemWrapper.modelData.tooltipTitle || trayItemWrapper.modelData.title || trayItemWrapper.modelData.id
                            }
                        }
                    }
                }

                // Idle Inhibitor
                Rectangle {
                    id: idleItem
                    visible: showFull
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    color: "transparent"

                    Tip {
                        rootWindow: root
                        targetItem: idleItem
                        watcher: idleMouseArea
                        text: root.context.inhibitor.state.enabled ? "Activated" : "Deactivated"
                    }

                    CImage {
                        id: idleIcon
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        iconSource: root.context.inhibitor.state.enabled ? Icons.coffeeFilled : Icons.coffee
                        coloring: root.context.inhibitor.state.enabled ? root.colors.fg : root.colors.transparentFg
                    }

                    scale: idleMouseArea.containsPress ? 0.85 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: 100
                        }
                    }

                    MouseArea {
                        id: idleMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.context.inhibitor.state.enabled = !root.context.inhibitor.state.enabled
                    }
                }

                // VPN, only while connected
                Item {
                    id: vpnItem
                    visible: showFull && root.context.vpn.connected
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24

                    CImage {
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        iconSource: Icons.shieldCheck
                        coloring: root.colors.fg
                    }

                    MouseArea {
                        id: vpnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }

                    Tip {
                        rootWindow: root
                        targetItem: vpnItem
                        watcher: vpnMouse
                        text: root.context.vpn.active.map(c => c.name).join(", ")
                    }
                }

                // Network
                Rectangle {
                    id: netItem
                    visible: showFull && (root.context.network.wifiConnected || root.context.network.ethernetConnected)
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: netRow.implicitWidth + 10
                    color: "transparent"

                    RowLayout {
                        id: netRow
                        anchors.centerIn: parent
                        spacing: 5

                        CImage {
                            width: 14
                            iconSource: {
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
                        }

                        Text {
                            text: root.context.network.ifaceName
                            color: root.colors.fg
                            font {
                                family: root.colors.fontFamily
                                pixelSize: 14
                                bold: true
                            }
                        }
                    }

                    MouseArea {
                        id: netMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }

                    Tip {
                        rootWindow: root
                        targetItem: netItem
                        watcher: netMouse
                        text: {
                            if (root.context.network.ipv4 !== "")
                                return root.context.network.ipv4;
                            if (root.context.network.ipv6 !== "")
                                return root.context.network.ipv6;
                            return "...";
                        }
                    }
                }

                // BLT
                Rectangle {
                    id: bltItem
                    visible: showFull && (root.context.blt.adapter?.enabled ?? false)
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: bltRow.implicitWidth + 10
                    color: "transparent"

                    RowLayout {
                        id: bltRow
                        anchors.centerIn: parent
                        spacing: 5

                        CImage {
                            iconSource: root.context.blt.connected ? Icons.bluetoothConnected : Icons.bluetoothActive
                            width: 14
                        }

                        Text {
                            text: root.context.blt.adapter?.adapterId ?? ""
                            color: root.colors.fg

                            font {
                                family: root.colors.fontFamily
                                pixelSize: 14
                                bold: true
                            }
                        }
                    }

                    MouseArea {
                        id: bltMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }

                    Tip {
                        rootWindow: root
                        targetItem: bltItem
                        watcher: bltMouse
                        text: root.context.blt.connected ? `${root.context.blt.connected.name} ${root.context.blt.connected.batteryAvailable ? (root.context.blt.connected.battery * 100).toFixed(0).toString() + "%" : ""}` : "Not Paired"
                    }
                }

                // Volume
                Item {
                    id: volItem
                    visible: showFull
                    implicitWidth: volRect.width
                    implicitHeight: volRect.height

                    Rectangle {
                        id: volRect
                        color: "#00000000"
                        implicitWidth: 24
                        implicitHeight: 24

                        CImage {
                            coloring: root.context.pw.defaultSinkMuted ? root.colors.transparentFg : root.colors.fg
                            anchors.centerIn: parent
                            width: 14
                            iconSource: root.context.pw.getDefaultSinkVolumeSvg()
                        }
                    }

                    MouseArea {
                        id: volumeArea
                        anchors.fill: parent
                        hoverEnabled: true
                    }

                    Tip {
                        rootWindow: root
                        targetItem: volItem
                        watcher: volumeArea
                        text: `${(root.context.pw.volume * 100).toFixed(0)}% ${root.context.pw.sink?.description || root.context.pw.sink?.nickname || "No output device"}`
                    }
                }

                // Battery
                Item {
                    id: batItem

                    implicitWidth: batRect.width
                    implicitHeight: batRect.height

                    ClippingRectangle {
                        id: batRect
                        implicitHeight: parent.parent.height - 4
                        implicitWidth: batText.implicitWidth + 20
                        antialiasing: true
                        radius: root.colors.radiusSmall
                        color: {
                            if (root.context.power.batteryLow)
                                return Qt.hsla(root.colors.red.hslHue, root.colors.red.hslSaturation, root.colors.red.hslLightness, .5);
                            return Qt.hsla(root.colors.fg.hslHue, root.colors.fg.hslSaturation, root.colors.fg.hslLightness, .5);
                        }

                        Rectangle {
                            id: ranged
                            anchors.left: parent.left
                            anchors.top: parent.top
                            height: parent.height
                            width: parent.width * (root.context.power.battery?.percentage ?? 0)
                            color: root.context.power.batteryLow ? root.colors.red : root.colors.fg
                        }
                    }

                    Text {
                        id: batText
                        anchors.centerIn: parent
                        text: root.context.power.batteryPercentage
                        color: root.colors.bg

                        font {
                            family: root.colors.fontFamily
                            features: root.colors.fixedDigits
                            pixelSize: 13
                            bold: true
                        }
                    }

                    MouseArea {
                        id: batMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: batItem.clicked()
                    }

                    scale: batMouse.containsPress ? 0.90 : 1.0
                    Behavior on scale {
                        NumberAnimation {
                            duration: 100
                        }
                    }

                    signal clicked

                    Tip {
                        rootWindow: root
                        targetItem: batItem
                        watcher: batMouse
                        text: root.context.power.batteryAlternateText
                    }
                }
            }
        }
    }

    TrayContextMenu {
        id: trayContextMenu
        colors: root.colors
        screen: root.screen
    }
}
