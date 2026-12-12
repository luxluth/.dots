pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import "../Assets/"
import "../Core"

Item {
    id: root

    property Colors colors: null
    property Context context: null

    property real brightness: 0
    property bool _ready: false
    property real pendingBrightness: -1

    function setBrightness(v) {
        const percent = Math.max(1, Math.min(100, Math.round(v * 100)));
        brightness = percent / 100.0;
        pendingBrightness = percent;
        applyBrightness();
    }

    function applyBrightness() {
        if (pendingBrightness < 0 || setProc.running)
            return;
        const val = pendingBrightness;
        pendingBrightness = -1;
        setProc.command = ["brightnessctl", "s", val + "%"];
        setProc.running = true;
    }

    property string backlightDevice: ""
    readonly property string path: backlightDevice ? `/sys/class/backlight/${backlightDevice}` : ""
    property int maxBrightness: 96000

    Process {
        id: discoverProc
        command: ["sh", "-c", "ls /sys/class/backlight | head -n 1"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                const dev = data.trim();
                if (dev) {
                    root.backlightDevice = dev;
                    maxProc.running = true;
                    monitorProc.running = true;
                }
            }
        }
    }

    Process {
        id: maxProc
        running: false
        command: ["cat", `${root.path}/max_brightness`]
        stdout: SplitParser {
            onRead: data => {
                const val = parseInt(data.trim());
                if (!isNaN(val) && val > 0) {
                    root.maxBrightness = val;
                    brightProc.running = true;
                }
            }
        }
    }

    Process {
        id: brightProc
        command: ["cat", `${root.path}/brightness`]
        stdout: SplitParser {
            onRead: data => {
                const val = parseInt(data.trim());
                if (!isNaN(val)) {
                    brightness = val / root.maxBrightness;
                    if (!root._ready) {
                        Qt.callLater(() => {
                            root._ready = true;
                        });
                    }
                }
            }
        }
    }

    Process {
        id: setProc
        onExited: {
            if (pendingBrightness >= 0) {
                applyBrightness();
            }
        }
    }

    Process {
        id: monitorProc
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        running: false

        stdout: SplitParser {
            onRead: _ => brightProc.running = true
        }
    }

    Connections {
        target: root

        function onBrightnessChanged() {
            if (!root._ready) return;
            Qt.callLater(root.showOsd);
        }
    }

    function getBrightnessIcon() {
        if (root.brightness < 0.33)
            return Icons.sunLow;
        if (root.brightness < 0.66)
            return Icons.sunMid;
        return Icons.sunHigh;
    }

    function showOsd() {
        root.context?.osdLevel("brightness", root.getBrightnessIcon(), root.brightness, `${Math.round(root.brightness * 100)}%`);
    }
}
