export EDITOR=nvim
export VISUAL=nvim
if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
	exec "$HOME/.local/bin/start-mango"
fi
