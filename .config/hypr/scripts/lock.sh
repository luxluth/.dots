#!/bin/sh
# Locks the screen. If the Quickshell lock screen cannot start or crashes, hyprlock takes
# over, so there is always one of the two. Needs misc.allow_session_lock_restore in Hyprland.
ui="${LOCK_UI:-$HOME/.config/quickshell/Lock}"

# One at a time
exec 9>"$XDG_RUNTIME_DIR/lockscreen-$HYPRLAND_INSTANCE_SIGNATURE.lock"
flock -n 9 || exit 0

qs -p "$ui" 9>&- || exec hyprlock
