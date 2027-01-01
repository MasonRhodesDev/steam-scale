#!/bin/sh
set -u
lib=$(readlink -f "$1")
dir=$(readlink -f "$2")
unset DISPLAY WAYLAND_DISPLAY STEAM_SCALE_MONITORS STEAM_SCALE_LOG
failed=0
check() {
    LD_PRELOAD=$lib "$dir/$1" "$2" "$dir" || failed=1
}
check steam sdl_dlopened
check steam sdl_reloaded
check steam sdl_absent
check steam next_absent
check steamwebhelper sdl_linked
check steamwebhelper gdk_without_display
exit $failed
