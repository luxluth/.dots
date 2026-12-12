pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

import "../Assets/"
import "../Core"

Item {
    id: root

    property Colors colors: null
    property Context context: null

    property Pipewire pw: Pipewire
    property PwNode sink: pw.defaultAudioSink
    property PwNode source: pw.defaultAudioSource
    property bool defaultSinkMuted: sink?.audio ? sink.audio.muted : false
    property bool defaultSourceMuted: source?.audio ? source.audio.muted : true
    property real volume: sink?.audio ? sink.audio.volume : 0

    PwObjectTracker {
        objects: [root.sink, root.source].filter(o => o !== null)
    }

    Connections {
        target: root.sink ? root.sink.audio : null
        ignoreUnknownSignals: true

        function onVolumesChanged() {
            if (!root._ready) return;
            Qt.callLater(root.showOsd);
        }

        function onMutedChanged() {
            if (!root._ready) return;
            Qt.callLater(root.showOsd);
        }
    }

    Connections {
        target: root.source ? root.source.audio : null
        ignoreUnknownSignals: true

        function onMutedChanged() {
            if (!root._ready) return;
            if (root.context && root.context.osd) {
                root.context.osd(root.defaultSourceMuted ? Icons.micOff : Icons.micOn, root.defaultSourceMuted ? "Microphone Muted" : "Microphone Unmuted", root.source?.description ?? "Default Source");
            }
        }
    }

    property bool _ready: false
    Component.onCompleted: {
        Qt.callLater(() => {
            root._ready = true;
        });
    }

    onSourceChanged: {
        if (_ready && source) {
            if (root.context && root.context.osd) {
                root.context.osd(source.audio?.muted ? Icons.micOff : Icons.micOn, "Microphone Changed", source.description ?? "Default Source");
            }
        }
    }

    function getDefaultSinkVolumeSvg() {
        if (root.defaultSinkMuted)
            return Icons.volumeMute;
        if (root.volume <= 0.01)
            return Icons.volumeZero;
        if (root.volume < 0.5)
            return Icons.volumeLow;
        return Icons.volumeHigh;
    }

    function showOsd() {
        const label = root.sink ? (root.sink.description || root.sink.nickname || "Default Output") : "Default Output";
        root.context?.osdLevel("volume", root.getDefaultSinkVolumeSvg(), root.volume, label);
    }
}
