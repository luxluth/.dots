import Quickshell.Hyprland
import QtQuick

// Thin layer over Quickshell's native Hyprland IPC objects (no hyprctl polling).
Item {
    id: compositor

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
    // [class, title] of the focused window
    readonly property list<string> focused: [activeToplevel?.wayland?.appId ?? activeToplevel?.lastIpcObject?.class ?? "", activeToplevel?.title ?? ""]

    readonly property HyprlandWorkspace focusedWorkspace: Hyprland.focusedWorkspace
    // HyprlandWorkspace objects sorted by id (special workspaces have negative ids)
    readonly property var workspaces: [...Hyprland.workspaces.values].sort((a, b) => a.id - b.id)
    readonly property var workspaceIds: workspaces.map(ws => ws.id)

    readonly property bool hasWindows: windowCount(focusedWorkspace) > 0

    function windowCount(ws) {
        return ws?.toplevels?.values.length ?? 0;
    }

    function gotoWorkspace(wid) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wid} })`);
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

    Component.onCompleted: {
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }
}
