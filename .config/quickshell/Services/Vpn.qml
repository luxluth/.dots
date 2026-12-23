import QtQuick
import Quickshell.Io

// Tailscale, Mullvad and the VPN / WireGuard profiles of NetworkManager, as one list.
Item {
    id: root

    // Set while the list may be on screen, to refresh more often
    property bool watching: false

    // { id, name, state: "connected" | "connecting" | "disconnected" | "error", detail }
    property var connections: []

    readonly property var active: connections.filter(c => c.state === "connected")
    readonly property bool connected: active.length > 0
    readonly property bool connecting: connections.some(c => c.state === "connecting")
    readonly property string summary: {
        if (connecting)
            return connections.find(c => c.state === "connecting").detail;
        if (active.length === 0)
            return "Disconnected";
        return active.length === 1 ? active[0].name : `${active.length} connected`;
    }

    signal failed(string name, string reason)

    property var _tailscale: null
    property var _mullvad: null
    property var _profiles: []
    // Mullvad is only listed with a running subscription, or while its tunnel is not off
    property bool _mullvadPaid: false
    // id -> "Connecting..." / "Disconnecting..." while that command runs
    property var _pending: ({})

    onWatchingChanged: {
        if (!watching)
            return;
        refresh();
        if (!_mullvadPaid)
            mullvadExpiry.running = true;
    }

    function rebuild() {
        const mullvad = _mullvadPaid || (_mullvad && _mullvad.state !== "disconnected") ? _mullvad : null;
        const all = [_tailscale, mullvad, ..._profiles].filter(c => c !== null).map(c => _pending[c.id] ? Object.assign({}, c, {
                state: "connecting",
                detail: _pending[c.id]
            }) : c);
        // Keep the same array when nothing changed, so the rows are not recreated
        if (JSON.stringify(all) !== JSON.stringify(connections))
            connections = all;
    }

    function refresh() {
        for (const p of [tailscaleStatus, mullvadStatus, profileStatus]) {
            if (p.running)
                p.again = true;
            else
                p.running = true;
        }
    }

    function toggle(id) {
        const c = connections.find(c => c.id === id);
        if (!c || _pending[id])
            return;
        // A failed or half-open tunnel can still block traffic: the way out is to disconnect
        const on = c.state === "disconnected";
        let command;
        if (id === "tailscale")
            // No options on "up": with any, Tailscale demands every non-default setting again
            command = on ? ["timeout", "20", "tailscale", "up"] : ["tailscale", "down"];
        else if (id === "mullvad")
            command = ["mullvad", on ? "connect" : "disconnect"];
        else
            command = ["nmcli", "--wait", "20", "connection", on ? "up" : "down", "uuid", id];
        setPending(id, on ? "Connecting..." : "Disconnecting...");
        switcher.createObject(root, {
            command: command,
            connectionId: id,
            name: c.name
        }).running = true;
    }

    function setPending(id, label) {
        const next = Object.assign({}, _pending);
        if (label)
            next[id] = label;
        else
            delete next[id];
        _pending = next;
        rebuild();
    }

    Component {
        id: switcher

        Process {
            id: proc
            property string connectionId
            property string name
            stderr: StdioCollector {
                id: errors
            }
            onExited: code => {
                if (code !== 0)
                    root.failed(name, code === 124 ? "Timed out" : (errors.text.trim().split("\n")[0] || "Could not change the connection"));
                root.setPending(connectionId, "");
                root.refresh();
                proc.destroy();
            }
        }
    }

    // Prints nothing when the tool is not installed
    component Status: Process {
        id: status
        property bool again: false
        signal result(string text)

        stdout: StdioCollector {
            onStreamFinished: {
                status.result(text);
                root.rebuild();
            }
        }
        onExited: {
            if (again) {
                again = false;
                Qt.callLater(() => status.running = true);
            }
        }
    }

    function parse(text) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return null;
        }
    }

    Status {
        id: tailscaleStatus
        running: true
        command: ["sh", "-c", "command -v tailscale >/dev/null && exec tailscale status --json --peers=false 2>/dev/null"]
        onResult: text => {
            const s = root.parse(text);
            if (!s) {
                root._tailscale = null;
                return;
            }
            const states = {
                Running: "connected",
                Starting: "connecting"
            };
            root._tailscale = {
                id: "tailscale",
                name: "Tailscale",
                state: states[s.BackendState] ?? "disconnected",
                detail: s.BackendState === "Running" ? (s.TailscaleIPs?.[0] ?? "Connected") : (s.BackendState === "NeedsLogin" ? "Needs login" : (s.BackendState === "Starting" ? "Connecting..." : "Off"))
            };
        }
    }

    Status {
        id: mullvadStatus
        running: true
        command: ["sh", "-c", "command -v mullvad >/dev/null && exec mullvad status --json 2>/dev/null"]
        onResult: text => {
            const s = root.parse(text);
            if (!s) {
                root._mullvad = null;
                return;
            }
            const states = {
                connected: "connected",
                connecting: "connecting",
                disconnecting: "connecting",
                error: "error"
            };
            const place = [s.details?.location?.city, s.details?.location?.country].filter(x => x).join(", ");
            const details = {
                connected: place || "Connected",
                connecting: "Connecting...",
                disconnecting: "Disconnecting...",
                error: "Failed, internet may be blocked"
            };
            root._mullvad = {
                id: "mullvad",
                name: "Mullvad",
                state: states[s.state] ?? "disconnected",
                detail: details[s.state] ?? "Off"
            };
        }
    }

    // Keeps only the expiry date: the rest of the output includes the account number
    Status {
        id: mullvadExpiry
        running: true
        command: ["sh", "-c", "command -v mullvad >/dev/null && mullvad account get 2>/dev/null | sed -n 's/^Expires at: *//p'"]
        onResult: text => {
            // "2026-12-01 11:59:56 +01:00"
            const m = text.trim().match(/^(\S+) (\S+) (\S+)$/);
            root._mullvadPaid = m !== null && new Date(`${m[1]}T${m[2]}${m[3]}`) > new Date();
        }
    }

    Status {
        id: profileStatus
        running: true
        command: ["sh", "-c", "command -v nmcli >/dev/null && exec nmcli -t -f UUID,TYPE,STATE,NAME connection show 2>/dev/null"]
        onResult: text => {
            const profiles = [];
            for (const line of text.split("\n")) {
                const m = line.match(/^([^:]*):(vpn|wireguard):([^:]*):(.*)$/);
                // Mullvad's own tunnel also shows up here, and it has its own entry
                if (!m || /mullvad/i.test(m[4]))
                    continue;
                const state = m[3] === "activated" ? "connected" : (m[3] === "activating" || m[3] === "deactivating" ? "connecting" : "disconnected");
                profiles.push({
                    id: m[1],
                    name: m[4].replace(/\\(.)/g, "$1"),
                    state: state,
                    detail: state === "disconnected" ? "Off" : state === "connecting" ? (m[3] === "activating" ? "Connecting..." : "Disconnecting...") : (m[2] === "wireguard" ? "WireGuard" : "VPN")
                });
            }
            root._profiles = profiles.sort((a, b) => a.name.localeCompare(b.name));
        }
    }

    // Tunnels coming and going change the network interfaces, whoever started them
    Process {
        running: true
        command: ["ip", "-o", "monitor", "link", "address"]
        stdout: SplitParser {
            onRead: {
                if (!settle.running)
                    settle.start();
            }
        }
    }

    Timer {
        id: settle
        interval: 600
        onTriggered: root.refresh()
    }

    Timer {
        running: root.connecting || root.watching
        interval: root.connecting ? 1000 : 5000
        repeat: true
        onTriggered: root.refresh()
    }
}
