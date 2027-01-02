import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.WindowManager
import QtQuick

// Thin layer over Quickshell's native Hyprland IPC objects (no hyprctl polling), and over
// the workspaces that other compositors (Pattern) tell panels about.
Item {
    id: compositor

    readonly property bool isHyprland: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase() === "hyprland"

    // Hyprland.activeToplevel keeps the last focused window when switching to an empty
    // workspace, so only accept it if it is really on screen.
    readonly property HyprlandToplevel activeToplevel: {
        const top = Hyprland.activeToplevel;
        const wsId = top?.workspace?.id;
        if (wsId === undefined)
            return null;
        if (wsId === focusedWorkspace?.id)
            return top;
        // Special workspaces (negative ids) overlay the focused one
        return wsId < 0 && top.wayland?.activated ? top : null;
    }
    // [class, title] of the focused window. Only known on Hyprland.
    readonly property list<string> focused: [activeToplevel?.wayland?.appId ?? activeToplevel?.lastIpcObject?.class ?? "", activeToplevel?.title ?? ""]

    // The same properties as those of a HyprlandWorkspace that we use. The id is the number
    // that its key has, which changes when a workspace before it is gone.
    readonly property var windowsets: WindowManager.windowsets.map(set => ({
                id: Number(set.name),
                name: set.name,
                active: set.active,
                monitor: set.projection?.screens[0] ?? null,
                windowset: set
            }))

    readonly property var focusedWorkspace: isHyprland ? Hyprland.focusedWorkspace : (windowsets.find(ws => ws.active) ?? null)
    // Sorted by id (special workspaces of Hyprland have negative ids)
    readonly property var workspaces: [...(isHyprland ? Hyprland.workspaces.values : windowsets)].sort((a, b) => a.id - b.id)
    readonly property var workspaceIds: workspaces.map(ws => ws.id)

    readonly property bool hasWindows: windowCount(focusedWorkspace) > 0

    function windowCount(ws) {
        // Pattern does not tell, but keeps no empty workspace other than the focused one.
        if (ws?.windowset)
            return 1;
        return ws?.toplevels?.values.length ?? 0;
    }

    function gotoWorkspace(wid) {
        if (isHyprland)
            Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wid} })`);
        else
            workspaces.find(ws => ws.id === wid)?.windowset.activate();
    }

    function gotoWorkspaceStep(dt) {
        if (!focusedWorkspace || workspaces.length === 0)
            return;

        let target = focusedWorkspace.id + dt;

        if (target < 1)
            target = workspaces[workspaces.length - 1].id;

        if (!workspaceIds.includes(target))
            return;

        if (target === focusedWorkspace.id)
            return;
        gotoWorkspace(target);
    }

    // Pattern's overview of all workspaces. It stays closed on Hyprland.
    readonly property QtObject overview: QtObject {
        id: overview

        // 0 is closed and 1 is open. It follows the fingers that hold it on the way.
        property real progress: 0
        // Of the workspace that is chosen there: null is a new one.
        property var chosen: null

        property var workspaces: []
        property var allWindows: []

        readonly property int number: workspaces.find(ws => ws.id === chosen)?.number ?? 0
        readonly property var windows: chosen === null ? [] : allWindows.filter(w => w.workspace === chosen)
    }

    Socket {
        id: patternEvents
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/pattern/${Quickshell.env("WAYLAND_DISPLAY")}.events`
        connected: !compositor.isHyprland
        parser: SplitParser {
            onRead: line => {
                const event = JSON.parse(line);
                if (event.event === "overview") {
                    overview.progress = event.progress ?? (event.open ? 1 : 0);
                    overview.chosen = event.workspace;
                } else if (event.event === "workspaces") {
                    overview.workspaces = event.workspaces;
                } else if (event.event === "windows") {
                    overview.allWindows = event.windows;
                }
            }
        }
    }

    // Pattern starts the lock screen itself, and again should it crash. Nobody else may.
    function lock() {
        if (isHyprland)
            lockByScript();
        else if (!lockRequest.connected)
            lockRequest.connected = true;
    }

    function lockByScript() {
        // Detached so the lock screen outlives this button and shell reloads
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/lock.sh"]);
    }

    Socket {
        id: lockRequest
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/pattern/${Quickshell.env("WAYLAND_DISPLAY")}.actions`
        property bool answered: false

        onConnectedChanged: {
            if (!connected)
                return;
            answered = false;
            write('{"action":"lock"}\n');
            flush();
        }
        parser: SplitParser {
            onRead: line => {
                lockRequest.answered = true;
                lockRequest.connected = false;
                const answer = JSON.parse(line);
                if (!answer.ok) {
                    console.warn("Pattern does not lock the screen:", answer.error);
                    compositor.lockByScript();
                }
            }
        }
        onError: error => {
            if (connected || answered)
                return;
            console.warn("Cannot ask Pattern to lock the screen");
            compositor.lockByScript();
        }
    }

    Component.onCompleted: {
        if (!isHyprland)
            return;
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }
}
