local p = pattern

p.env("QT_QPA_PLATFORM", "wayland")
p.env("QT_QPA_PLATFORMTHEME", "gtk3")
p.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
p.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
p.env("SDL_VIDEODRIVER", "wayland")
