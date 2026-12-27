pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import Quickshell.Services.Notifications
import "../Services/"
import "../Assets/"

Item {
    id: root

    property QtObject window: null
    required property var persisted

    // Screen of the focused Hyprland monitor; falls back to the primary bar's screen.
    readonly property ShellScreen focusedScreen: {
        const name = Hyprland.focusedMonitor?.name;
        const found = name ? Quickshell.screens.find(s => s.name === name) : null;
        return found ?? (window?.screen ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null));
    }
    property Colors colors: null
    property string theme: "prefer-dark"
    property string time: Qt.formatTime(clock.date, "hh:mm AP")
    property string date: Qt.formatDate(clock.date, "dddd, d MMMM yyyy")
    property Compositor compositor: comp
    property Power power: pwr
    property Volume pw: pipewire
    property IInhibitor inhibitor: inhibit
    property Blue blt: blue
    property Network network: net
    property Vpn vpn: vpnService
    property Brightness brightness: bright
    property SystemInfo system: sysInfo
    property Peripherals peripherals: periph
    property Privacy privacy: privacyService

    property bool airplaneMode: !network.wifiEnabled && !(blt.adapter?.enabled ?? false)

    onAirplaneModeChanged: {
        root.osd(Icons.plane, airplaneMode ? "Airplane Mode On" : "Airplane Mode Off", airplaneMode ? "Wi-Fi and Bluetooth off" : "Wireless is back on");
    }

    signal popup(string message, var actions, string defaultAction)
    signal passwordPrompt(string title, var callback)
    signal osd(string icon, string title, string subtitle)
    signal osdLevel(string kind, string icon, real value, string label)
    signal notificationReceived(Notification notification)

    property bool dnd: false
    property alias notificationTimes: notif.notificationTimes
    property alias nsTracked: notif.tracked
    property Notifier notifier: notif
    property MediaPlayer media: mediaPlayer

    function timeAgo(date) {
        clock.minutes; // read so that bindings calling this refresh every minute
        return notif.timeAgo(date);
    }

    SystemInfo {
        id: sysInfo
    }

    Brightness {
        id: bright
        colors: root.colors
        context: root
    }

    MediaPlayer {
        id: mediaPlayer
    }

    Network {
        id: net
        onConnectionFailed: (name, reasonStr) => {
            root.popup("Failed to connect to " + name + ". " + (reasonStr === "NoSecrets" ? "Incorrect password." : "Please check your network settings."), [{id: "ok", text: "OK", _signal: () => {}}], "ok");
        }
    }

    Vpn {
        id: vpnService
        onFailed: (name, reason) => root.osd(Icons.shield, `${name} failed`, reason)
    }

    Blue {
        id: blue
        onDeviceStatusChanged: (icon, title, subtitle) => root.osd(icon, title, subtitle)
    }

    IInhibitor {
        id: inhibit
        binding: root.window
        onStatusChanged: (icon, title, subtitle) => root.osd(icon, title, subtitle)
    }

    Volume {
        id: pipewire
        colors: root.colors
        context: root
    }

    Compositor {
        id: comp
    }

    Power {
        id: pwr
    }

    Peripherals {
        id: periph
        onOsd: (icon, title, subtitle) => root.osd(icon, title, subtitle)
    }

    Privacy {
        id: privacyService
        persisted: root.persisted
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Notifier {
        id: notif
        persisted: root.persisted
        onNotificationReceived: n => root.notificationReceived(n)
    }

    Process {
        id: colorScheme
        running: true
        command: ["fish", "-c", "dconf read /org/gnome/desktop/interface/color-scheme && dconf watch /org/gnome/desktop/interface/color-scheme"]
        stdout: SplitParser {
            onRead: data => {
                let d = data.trim();
                if (!d.startsWith("/") && d.length > 0) {
                    const scheme = d.replace("\'", "").replace("\'", "");
                    root.theme = scheme;
                }
            }
        }
    }
}
