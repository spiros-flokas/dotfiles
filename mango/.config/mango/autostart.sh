#!/bin/sh
# Started once by mango.
mako &
playerctld daemon
waybar &
# monitor and RGB off after 10 minutes
swayidle -w timeout 600 'wlopm --off DP-1; openrgb -p screen_off' \
    resume 'wlopm --on DP-1; openrgb -p active' &
# random wallpaper
swaybg -m fill -i "$(find -L ~/Pictures/Wallpapers -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) | shuf -n1)" &
# a portal left from another session does not see this one
sleep 1
systemctl --user try-restart xdg-desktop-portal.service
