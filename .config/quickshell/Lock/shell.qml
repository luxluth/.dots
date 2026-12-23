import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

// The lock screen. A folder and process of its own, so nothing done to the bar can touch it:
//   ~/.config/hypr/scripts/lock.sh
// The linked folders are the shared ones of the bar: Quickshell cannot read outside its own.
// To try it out with a way back, LOCK_TRIAL=1 unlocks by itself after 30 seconds.
ShellRoot {
    id: root

    // Never reload while locked
    settings.watchFiles: false

    property string secret: ""
    property int notifications: 0
    signal rejected

    function attempt(text) {
        if (pam.active)
            return;
        secret = text;
        if (!pam.start()) {
            secret = "";
            rejected();
        }
    }

    // Coming in: the desktop dissolves into its own wallpaper, the session locks, then the
    // clock rises. Going out is the same backwards. The veil is a normal window under the
    // lock, so nothing private is ever copied or shown.
    property var pictures: ({})
    property real veil: 0
    property bool leaving: false

    function enter() {
        if (!enterFade.running && !lock.locked && !leaving)
            enterFade.start();
    }

    function unlock() {
        if (leaving)
            return;
        leaving = true;
        leave.start();
    }

    NumberAnimation {
        id: enterFade
        target: root
        property: "veil"
        to: 1
        duration: 240
        easing.type: Easing.OutCubic
        onFinished: lock.locked = true
    }

    SequentialAnimation {
        id: leave
        PauseAnimation {
            duration: 180
        }
        ScriptAction {
            script: lock.locked = false
        }
        NumberAnimation {
            target: root
            property: "veil"
            to: 0
            duration: 320
            easing.type: Easing.InOutCubic
        }
        ScriptAction {
            script: Qt.quit()
        }
    }

    // Whatever happens to the fade, the screen locks. And if it does not, lock.sh sees the
    // failure and starts hyprlock.
    Timer {
        interval: 1200
        running: true
        onTriggered: {
            if (!root.leaving)
                lock.locked = true;
        }
    }
    Timer {
        interval: 4000
        running: true
        onTriggered: {
            if (!lock.secure && !root.leaving)
                Qt.exit(1);
        }
    }

    Process {
        running: true
        command: ["awww", "query"]
        stdout: StdioCollector {
            // ": eDP-1: 1600x1000, scale: 1.2, currently displaying: image: /path"
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^[^:]*: ([^:]+): .*currently displaying: (image|color): (.+)$/);
                    if (m)
                        found[m[1]] = m[2] === "image" ? { path: m[3] } : { fill: "#" + m[3].replace(/^(#|0x)/, "").slice(0, 6) };
                }
                root.pictures = found;
                root.asked = true;
            }
        }
    }
    property bool asked: false

    Variants {
        id: veils
        model: Quickshell.screens

        PanelWindow {
            id: veilWindow
            required property var modelData
            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            // Typing is held back while the desktop fades, and given back at once after
            WlrLayershell.keyboardFocus: root.leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusiveZone: -1
            WlrLayershell.namespace: "qs-lock-veil"
            mask: Region {
                item: root.leaving ? null : veilPicture
            }

            Wallpaper {
                id: veilPicture
                anchors.fill: parent
                opacity: root.veil
                picture: root.pictures[veilWindow.modelData.name]
                readonly property bool go: root.asked && ready
                onGoChanged: {
                    if (go)
                        root.enter();
                }
            }
        }
    }

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (!responseRequired)
                return;
            respond(root.secret);
            root.secret = "";
        }
        onCompleted: result => {
            root.secret = "";
            if (result === PamResult.Success)
                root.unlock();
            else
                root.rejected();
        }
    }

    WlSessionLock {
        id: lock
        locked: false

        WlSessionLockSurface {
            id: screenSurface
            color: "black"

            LockSurface {
                id: content
                anchors.fill: parent
                focus: true
                picture: root.pictures[screenSurface.screen?.name]
                Component.onCompleted: arrived = true
                property bool arrived: false
                shown: arrived && !root.leaving
                notifications: root.notifications
                onSubmitted: text => root.attempt(text)

                Connections {
                    target: root
                    function onRejected() {
                        content.field.reject();
                    }
                }
            }
        }
    }

    // Only the number: the messages themselves stay private
    Process {
        id: countNotifications
        running: true
        command: ["qs", "ipc", "call", "notifications", "count"]
        stdout: StdioCollector {
            onStreamFinished: root.notifications = parseInt(text) || 0
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: countNotifications.running = true
    }

    Timer {
        interval: 30000
        running: Quickshell.env("LOCK_TRIAL") === "1"
        onTriggered: root.unlock()
    }
}
