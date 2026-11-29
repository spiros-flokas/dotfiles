#!/bin/bash
while :; do
  out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
  v=${out#Volume: }
  if [[ -z $out ]]; then vol="vol -"
  elif [[ $v == *MUTED* ]]; then vol="vol muted"
  else v=${v%% *}; vol="vol $((10#${v/./}))%"; fi
  printf '%s | %(%a %d %b %H:%M)T\n' "$vol" -1
  sleep 2
done
