pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire

// What is watching or listening right now: camera, microphone, location, screen capture.
Item {
    id: root

    // Holds the capture count across config reloads: Hyprland only reports changes
    required property var persisted

    // Fixed colors, because the meaning must not change with the wallpaper
    readonly property list<Sensor> sensors: [
        Sensor {
            label: "Camera"
            tint: "#30d158"
            apps: root.names([...root._cameraApps, ...root._cameraLinks.map(root.appName)])
            inUse: root._cameraApps.length > 0 || root._cameraLinks.length > 0
        },
        Sensor {
            label: "Microphone"
            tint: "#ff9f0a"
            apps: root.names(root._micLinks.map(root.appName))
            inUse: root._micLinks.length > 0
        },
        Sensor {
            label: "Location"
            tint: "#0a84ff"
            inUse: root._locating
        },
        Sensor {
            label: "Screen capture"
            tint: "#ff453a"
            apps: root.names([...root._screenLinks.map(root.appName), ...(root._recorder ? ["GPU Screen Recorder"] : [])])
            inUse: root.persisted.screencasts > 0 || root._recorder || root._screenLinks.length > 0
        }
    ]
    readonly property bool active: sensors.some(s => s.active)
    readonly property string summary: sensors.filter(s => s.active).map(s => s.apps.length > 0 ? `${s.label}: ${s.apps.join(", ")}` : s.label).join("\n")

    property var _cameraApps: []
    property bool _recorder: false
    property bool _locating: false

    component Sensor: Item {
        id: sensor

        property string label
        property color tint
        property bool inUse: false
        property var apps: []
        property bool active: false

        // Screenshots and apps listing the cameras last a fraction of a second. Once shown,
        // stay a little, so that a stream restarting does not blink.
        Timer {
            running: sensor.inUse !== sensor.active
            interval: sensor.inUse ? 700 : 1200
            onTriggered: sensor.active = sensor.inUse
        }
    }

    function names(list) {
        return [...new Set(list.filter(n => n))];
    }

    function appName(link) {
        const node = link.target;
        return node?.properties["application.name"] || node?.description || node?.name || "";
    }

    //// PipeWire: a link goes from a source to the app reading it

    readonly property var _links: Pipewire.linkGroups.values.filter(l => l.source && l.target)
    readonly property var _micAll: _links.filter(l => l.source.type === PwNodeType.AudioSource && l.target.type === PwNodeType.AudioInStream)
    readonly property var _cameraAll: _links.filter(l => /^(v4l2|libcamera)_input/.test(l.source.name))
    // Streams of the Hyprland portal
    readonly property var _screenAll: _links.filter(l => l.source.name.startsWith("xdph-streaming"))

    // A muted or paused app keeps its link, but not in the active state
    readonly property var _micLinks: _micAll.filter(l => l.state === PwLinkState.Active)
    readonly property var _cameraLinks: _cameraAll.filter(l => l.state === PwLinkState.Active)
    readonly property var _screenLinks: _screenAll.filter(l => l.state === PwLinkState.Active)

    // The state of a link and the properties of a node are only filled in while tracked
    PwObjectTracker {
        objects: [..._all, ..._all.map(l => l.target)]
        readonly property var _all: [...root._micAll, ...root._cameraAll, ...root._screenAll]
    }

    //// Hyprland: every capture that goes through the compositor

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "screencast")
                return;
            const started = event.data.startsWith("1");
            root.persisted.screencasts = Math.max(0, root.persisted.screencasts + (started ? 1 : -1));
        }
    }

    //// Apps opening /dev/video* themselves, and gpu-screen-recorder, which reads from the GPU

    Process {
        running: true
        command: [Qt.resolvedUrl("../scripts/privacy_listener.py").toString().replace("file://", "")]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const state = JSON.parse(data);
                    root._cameraApps = state.camera;
                    root._recorder = state.recorder;
                } catch (e) {
                    console.error("[Privacy] Failed to parse listener output:", e, data);
                }
            }
        }
    }

    //// GeoClue

    Process {
        running: true
        command: ["sh", "-c", "d=org.freedesktop.GeoClue2; p=/org/freedesktop/GeoClue2/Manager; gdbus call --system --dest $d --object-path $p --method org.freedesktop.DBus.Properties.GetAll $d.Manager 2>/dev/null; exec gdbus monitor --system --dest $d --object-path $p"]
        stdout: SplitParser {
            onRead: data => {
                const m = data.match(/'InUse': <(true|false)>/);
                if (m)
                    root._locating = m[1] === "true";
                else if (data.includes("does not have an owner"))
                    root._locating = false; // It quits when nobody needs it
            }
        }
    }
}
