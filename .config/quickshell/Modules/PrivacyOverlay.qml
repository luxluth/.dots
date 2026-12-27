pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import "../Components"
import "../Core"

// The dots of the bar, for screens where a fullscreen window covers it.
Variants {
    id: root

    required property Context context

    model: Quickshell.screens

    delegate: PanelWindow {
        id: win
        required property var modelData

        // Not workspace.hasFullscreen: that is also true for maximized windows, which leave the bar visible
        readonly property bool covered: Hyprland.monitorFor(modelData)?.activeWorkspace?.toplevels.values.some(t => t.wayland?.fullscreen) ?? false

        screen: modelData
        visible: covered && root.context.privacy.active
        anchors {
            top: true
            right: true
        }
        margins {
            top: 8
            right: 8
        }
        implicitWidth: 64
        implicitHeight: 16
        color: "transparent"

        // Clicks go to the window below
        mask: Region {}

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "qs-privacy"

        PrivacyDots {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            sensors: root.context.privacy.sensors
        }
    }
}
