import Quickshell.Services.UPower
import QtQuick
import Quickshell.Io

Item {
    id: root
    property UPowerDevice battery: {
        const list = UPower.devices.values;
        const found = list.find(d => d.type === UPowerDeviceType.Battery);
        return found || (list.length > 0 ? list[0] : null);
    }
    // battery is null until UPower has answered, and on machines without one
    property bool batteryCharging: battery?.state === UPowerDeviceState.Charging
    property string batteryPercentage: battery ? `${(battery.percentage * 100).toFixed(batteryCharging ? 1 : 0)}${getIcon()}` : "..."
    property bool batteryLow: battery !== null && battery.percentage <= 0.2
    property string batteryAlternateText: getAlternateText()
    property int profile: Power.PowerProfile.Balanced

    enum PowerProfile {
        Balanced = 0,
        Performance = 1,
        PowerSaver = 2
    }

    function cycle() {
        if (profile === Power.PowerProfile.Balanced) {
            root.profile = Power.PowerProfile.Performance;
        } else if (profile === Power.PowerProfile.Performance) {
            root.profile = Power.PowerProfile.PowerSaver;
        } else if (profile === Power.PowerProfile.PowerSaver) {
            root.profile = Power.PowerProfile.Balanced;
        }
        setPowerProfile.running = true;
    }

    function profileToText(profile: int): string {
        if (profile === Power.PowerProfile.Balanced) {
            return "balanced";
        } else if (profile === Power.PowerProfile.Performance) {
            return "performance";
        } else if (profile === Power.PowerProfile.PowerSaver) {
            return "power-saver";
        }
    }

    function getIcon(): string {
        return batteryCharging ? "/100" : "";
    }

    function getAlternateText() {
        if (batteryCharging) {
            if (!battery?.timeToFull)
                return '...';
            const time = secondsToFormat(battery.timeToFull);
            return `Full in ${time.hours}h${time.minutes}m`;
        } else {
            if (!battery?.timeToEmpty)
                return '...';
            const time = secondsToFormat(battery.timeToEmpty);
            return `Empty in ${time.hours}h${time.minutes}m`;
        }
    }

    function secondsToFormat(secs) {
        if (!secs || isNaN(secs))
            return {
                hours: 0,
                minutes: 0,
                seconds: 0
            };
        return {
            hours: Math.floor(secs / 3600),
            minutes: Math.floor((secs % 3600) / 60),
            seconds: Math.floor(secs % 60)
        };
    }

    Process {
        id: getPowerProfile
        running: true
        command: ["powerprofilesctl", "get"]
        stdout: SplitParser {
            onRead: data => {
                let d = data.trim();
                if (d == "balanced") {
                    root.profile = Power.PowerProfile.Balanced;
                } else if (d == "power-saver") {
                    root.profile = Power.PowerProfile.PowerSaver;
                } else if (d == "performance") {
                    root.profile = Power.PowerProfile.Performance;
                }
            }
        }
    }

    Process {
        id: setPowerProfile
        command: ["powerprofilesctl", "set", root.profileToText(root.profile)]
    }
}
