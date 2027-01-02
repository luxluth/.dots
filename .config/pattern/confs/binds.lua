local VARS = require("confs.variables")
local p = pattern

p.bind("SUPER + M", p.actions.quit())
p.bind("SUPER + R", p.actions.reload_config())
p.bind("SUPER + L", p.actions.lock())

p.bind("SUPER + T", p.actions.exec_cmd(VARS.terminal))
p.bind("SUPER + S", p.actions.exec_cmd(VARS.menu))
p.bind("SUPER + E", p.actions.exec_cmd(VARS.fileManager))
p.bind("SUPER + C", p.actions.exec_cmd("qs ipc call cc toggle"))
p.bind("SUPER + SHIFT + T", p.actions.exec_cmd("~/.bin/theme-switch.fish"))
p.bind("SUPER + F9", p.actions.shortcut({ app = "kitty", id = "talk" }))
p.bind("Print", p.actions.screenshot())

p.bind("SUPER + Q", p.actions.window.close())
p.bind("SUPER + F", p.actions.window.fullscreen())

p.bind("SUPER + Tab", p.actions.overview())
p.bind("SUPER + ALT + Left", p.actions.workspace.focus({ previous = true }))
p.bind("SUPER + ALT + Right", p.actions.workspace.focus({ next = true }))

for i = 1, 10 do
	p.bind("SUPER + code:" .. (i + 9), p.actions.workspace.focus({ workspace = i }))
	p.bind("SUPER + SHIFT + code:" .. (i + 9), p.actions.window.move({ workspace = i }))
end

-- BTN_LEFT = 272, BTN_MIDDLE = 274
p.bind("SUPER + mouse:272", p.actions.window.drag(), { mouse = true })
p.bind("SUPER + mouse:274", p.actions.window.resize(), { mouse = true })

p.bind("XF86AudioRaiseVolume", p.actions.exec_cmd(VARS.scriptsDir .. "/voldb.fish up"))
p.bind("XF86AudioLowerVolume", p.actions.exec_cmd(VARS.scriptsDir .. "/voldb.fish down"))
p.bind("XF86AudioMute", p.actions.exec_cmd(VARS.scriptsDir .. "/voldb.fish mute"))
p.bind("XF86AudioMicMute", p.actions.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))

p.bind("XF86MonBrightnessUp", p.actions.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
p.bind("XF86MonBrightnessDown", p.actions.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

p.bind("XF86AudioNext", p.actions.exec_cmd("playerctl next"))
p.bind("XF86AudioPause", p.actions.exec_cmd("playerctl play-pause"))
p.bind("XF86AudioPlay", p.actions.exec_cmd("playerctl play-pause"))
p.bind("XF86AudioPrev", p.actions.exec_cmd("playerctl previous"))
