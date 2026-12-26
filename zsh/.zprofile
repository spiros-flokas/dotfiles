export EDITOR=nvim
export VISUAL=nvim
# -l: already a login shell. Without it niri-session starts another one, which reads this file again and loops.
if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
	"$HOME/.local/bin/dms-random-wall" >/dev/null
	exec niri-session -l
fi
