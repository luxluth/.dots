import QtQuick
import Quickshell
import "../Assets"
import "../Core"

QtObject {
    id: root
    required property Context context
    required property Colors colors

    // `isActive` is a function so that flipping a switch does not rebuild this list, which
    // would recreate every button and cut its animation short
    readonly property var toggles: actions.filter(a => a.isActive)
    readonly property var session: ["lock", "logout", "restart", "power"].map(id => actions.find(a => a.id === id))

    property var actions: [
        {
            id: "airplane",
            label: "Airplane",
            isActive: () => root.context.airplaneMode,
            icon: Icons.plane,
            action: (item, proc, wasActive) => {
                if (wasActive) {
                    root.context.network.wifiEnabled = true;
                    root.context.blt.setEnabled(true);
                } else {
                    root.context.network.wifiEnabled = false;
                    root.context.blt.setEnabled(false);
                }
            }
        },
        {
            id: "dnd",
            label: "Silent",
            isActive: () => root.context.dnd,
            icon: Icons.bellOff,
            action: (item, proc) => {
                context.dnd = !context.dnd;
            }
        },
        {
            id: "logout",
            label: "Log out",
            icon: Icons.logOut,
            action: (item, proc) => {
                context.popup("Are you sure you want to logout ?", [
                    {
                        id: "cancel",
                        text: "Cancel",
                        _signal: () => {
                            proc.command = ["fish", "-c", "qs ipc call cc toggle"];
                            proc.running = true;
                        }
                    },
                    {
                        id: "logout",
                        text: "Logout",
                        _signal: () => {
                            proc.command = ["fish", "-c", "loginctl terminate-user $USER"];
                            proc.running = true;
                        }
                    },
                ], "cancel");
            }
        },
        {
            id: "restart",
            label: "Restart",
            icon: Icons.rotateCCW,
            action: (item, proc) => {
                context.popup("Are you sure you want to reboot?", [
                    {
                        id: "cancel",
                        text: "Cancel",
                        _signal: () => {
                            proc.command = ["fish", "-c", "qs ipc call cc toggle"];
                            proc.running = true;
                        }
                    },
                    {
                        id: "reboot",
                        text: "Reboot",
                        _signal: () => {
                            proc.command = ["systemctl", "reboot"];
                            proc.running = true;
                        }
                    },
                    {
                        id: "frimware",
                        text: "Firmware setup",
                        _signal: () => {
                            proc.command = ["systemctl", "reboot", "--firmware-setup"];
                            proc.running = true;
                        }
                    }
                ], "cancel");
            }
        },
        {
            id: "lock",
            label: "Lock",
            icon: Icons.lock,
            action: (item, proc) => {
                // Detached so the lock screen outlives this button and shell reloads
                Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/lock.sh"]);
            }
        },
        {
            id: "power",
            label: "Power",
            icon: Icons.power,
            danger: true,
            action: (item, proc) => {
                context.popup("Are you sure you want to shutdown the machine ?", [
                    {
                        id: "cancel",
                        text: "Cancel",
                        _signal: () => {
                            proc.command = ["fish", "-c", "qs ipc call cc toggle"];
                            proc.running = true;
                        }
                    },
                    {
                        id: "hibernate",
                        text: "Hibernate",
                        _signal: () => {
                            proc.command = ["systemctl", "hibernate"];
                            proc.running = true;
                        }
                    },
                    {
                        id: "shutdown",
                        text: "Shutdown",
                        _signal: () => {
                            proc.command = ["systemctl", "poweroff"];
                            proc.running = true;
                        }
                    },
                ], "cancel");
            }
        },
    ]
}
