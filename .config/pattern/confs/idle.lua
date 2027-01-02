local p = pattern

p.config({
	lock = {
		command = { "qs -p ~/.config/quickshell/Lock", "hyprlock" },
		permissions = { "screen" }, -- hyprlock needs it
	},

	idle = {
		dim = 150,
		lock = 300,
		screen_off = 330,
		suspend = 1800,
	},
})
