local VARS = require("confs.variables")
local p = pattern

p.on("@start", function()
	p.exec_cmd("wlsunset -T 6000 -t 5500")
	p.exec_cmd("awww-daemon & " .. VARS.scriptsDir .. "/bg.fish")
	p.exec_cmd("qs")
	p.exec_cmd("fcitx5 -d")

	p.exec_cmd(VARS.scriptsDir .. "/nvim.fish")

	p.exec_cmd(
		"dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP; "
			.. VARS.scriptsDir
			.. "/portal.fish"
	)
	p.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
	p.exec_cmd("gnome-keyring-daemon --start --components=pkcs11,secrets,ssh")

	p.exec_cmd("seekr --silent")
end)
