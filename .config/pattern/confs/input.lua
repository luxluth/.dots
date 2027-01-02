local p = pattern

p.config({
	input = {
		kb_layout = "be",
		kb_variant = "oss",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
		repeat_rate = 30,
		repeat_delay = 500,

		sensitivity = 0.2, -- -1.0 - 1.0, 0 means no modification.

		touchpad = {
			natural_scroll = true,
			disable_while_typing = false,
		},
		mouse = { accel_profile = "flat", sensitivity = 0.5, scroll_factor = 1 },
	},

	gestures = {
		workspace_swipe_invert = false,
		workspace_swipe_threshold = 300,
	},
})

p.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
p.gesture({ fingers = 3, direction = "vertical", action = "overview" })
