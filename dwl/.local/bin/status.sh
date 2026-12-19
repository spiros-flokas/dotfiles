#!/bin/bash
# Status line for the dwl bar: Spotify track, CPU, RAM, volume, date and time.
max=50                          # max characters for "artist - title"
icon_play=$'\uf1bc'             # Nerd Font: spotify
icon_pause=$'\uf04c'            # Nerd Font: pause
icon_cpu=$'\uf2db'              # Nerd Font: microchip
icon_ram=$'\U000f035b'          # Nerd Font: memory
icon_vol=$'\uf028'              # Nerd Font: volume
icon_mute=$'\uf026'             # Nerd Font: volume off
track=

# playerctl prints a line only when something changes.
exec {music}< <(exec playerctl --player=spotifast --follow metadata \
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

sys="$icon_cpu - | $icon_ram -"
prev_total=0 prev_idle=0 prev_us=0

update_sys() {
  local now=${EPOCHREALTIME//[!0-9]/} dt        # microseconds
  dt=$((now - prev_us))
  (( dt < 1000000 )) && return                  # early wake: keep old values

  local key val mem_total=0 mem_avail=0 used
  while read -r key val _; do
    case $key in
      MemTotal:) mem_total=$val ;;
      MemAvailable:) mem_avail=$val; break ;;
    esac
  done < /proc/meminfo
  used=$(((mem_total - mem_avail) * 10 / 1048576)) # tenths of GiB
  local user nice system idle iowait irq softirq steal total cpu="$icon_cpu -"
  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  total=$((user + nice + system + idle + iowait + irq + softirq + steal))
  idle=$((idle + iowait))
  if (( prev_total && total > prev_total )); then
    printf -v cpu '%s %2d%%' "$icon_cpu" $((100 - 100 * (idle - prev_idle) / (total - prev_total)))
  fi
  
  prev_us=$now prev_total=$total prev_idle=$idle

  sys="$cpu | $icon_ram $((used / 10)).$((used % 10))G"
}

while :; do
  out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
  v=${out#Volume: }
  if [[ -z $out ]]; then vol="$icon_vol -"
  elif [[ $v == *MUTED* ]]; then vol="$icon_mute"
  else v=${v%% *}; vol="$icon_vol $((10#${v/./}))%"; fi
  update_sys
  printf '%s%s | %s | %(%a %d %b %H:%M)T\n' "$track" "$sys" "$vol" -1
  
  # Wait up to 2s, but wake up immediately on a Spotify change.
  if read -r -t 2 -u "$music" line; then
    update_track "$line"
  elif (( $? <= 128 )); then   # playerctl exited: avoid a busy loop
    sleep 2
  fi
done
