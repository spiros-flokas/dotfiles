#!/bin/bash
# Status line for the dwl bar: Spotify track, volume, date and time.
max=50                      # max characters for "artist - title"
icon_play=$'\uf1bc'         # Nerd Font: spotify
icon_pause=$'\uf04c'        # Nerd Font: pause
track=

# playerctl prints a line only when something changes.
exec {music}< <(exec playerctl --player=spotify --follow metadata \
  --format '{{status}}|{{artist}} - {{title}}' 2>/dev/null)
music_pid=$!
trap 'kill "$music_pid" 2>/dev/null' EXIT

update_track() {
  local state=${1%%|*} text=${1#*|} icon
  case $state in
    Playing) icon=$icon_play ;;
    Paused)  icon=$icon_pause ;;
    *)       track=; return ;;
  esac
  (( ${#text} > max )) && text="${text:0:max-1}…"
  track="$icon $text | "
}


while :; do
  out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
  v=${out#Volume: }
  if [[ -z $out ]]; then vol="vol -"
  elif [[ $v == *MUTED* ]]; then vol="vol muted"
  else v=${v%% *}; vol="vol $((10#${v/./}))%"; fi
  printf '%s%s | %(%a %d %b %H:%M)T\n' "$track" "$vol" -1
  
  # Wait up to 2s, but wake up immediately on a Spotify change.
  if read -r -t 2 -u "$music" line; then
    update_track "$line"
  elif (( $? <= 128 )); then   # playerctl exited: avoid a busy loop
    sleep 2
  fi
done
