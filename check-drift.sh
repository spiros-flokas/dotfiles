#!/usr/bin/env bash
# Drift check: live system vs. what this repo records. Read-only except --update.
#       ./check-drift.sh                report differences (exit 1 if any)
#       ./check-drift.sh --update       rewrite state/*.txt from the live system
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")"

drift=0
section() { printf '\n== %s\n' "$1"; }

enabled_system() { systemctl list-unit-files --state=enabled --no-legend | awk '{print $1}'; }
enabled_user()  { systemctl --user list-unit-files --state=enabled --no-legend | awk '{print $1}'; }

if [ "${1:-}" = --update ]; then
  mkdir -p state
  enabled_system | sort -u > state/enabled-system.txt
  enabled_user  | sort -u > state/enabled-user.txt
  echo "state/ updated"
  exit 0
fi

# stdin: live list. $1: title, $2: recorded file
compare_lists() {
  local live extra missing info=${3:-}
  section "$1"
  if [ ! -f "$2" ]; then drift=1; echo "no $2"; return; fi
  live=$(sort -u)
  extra=$(comm -23 <(printf '%s\n' "$live") <(sort -u "$2"))
  missing=$(comm -13 <(printf '%s\n' "$live") <(sort -u "$2"))
  if [ -n "$extra" ]; then drift=1; echo "live, not in $2:"; sed 's/^/ /' <<<"$extra"; fi
  if [ -n "$missing" ]; then [ -n "$info" ] || drift=1; echo "in $2, not live:"; sed 's/^/ /' <<<"$missing"; fi
}

compare_lists "Native packages" pkglist.txt < <(pacman -Qqen)
compare_lists "AUR packages" aurlist.txt info < <(pacman -Qqem)
compare_lists "Enabled system units" state/enabled-system.txt < <(enabled_system)
compare_lists "Enabled user units" state/enabled-user.txt < <(enabled_user)

section "system/ files (repo vs live)"
sudo -v || exit 1
root_uuid=$(findmnt -no UUID /)
while IFS= read -r f; do
  live=/${f#system/}
  if ! sudo test -e "$live"; then drift=1; echo "missing:$live"
  elif ! cmp -s <(sed "s/ROOT_UUID/$root_uuid/" "$f") <(sudo cat "$live"); then drift=1; echo "differs:$live"
  fi
done < <(find system -type f | sort)

section "Stow packages (stow -n)"
for pkg in $(find . -mindepth 1 -maxdepth 1 -type d ! -name '.*' ! -name system ! -name state ! -name firefox -printf '%f\n' | sort); do
  out=$(stow -n -v "$pkg" 2>&1 | grep -v 'simulation mode')
  if [ -n "$out" ]; then drift=1; echo "$pkg:"; sed 's/^/ /' <<<"$out";
fi
done

section "Firefox user.js"
repo_js=$(find firefox -name user.js | head -n1)
live_js=$(find ~/.config/mozilla/firefox -maxdepth 2 -name user.js 2>/dev/null | head -n1)
if [ -z "$live_js" ]; then drift=1; echo "no user.js in a live  profile"
elif ! cmp -s "$repo_js" "$live_js"; then drift=1; echo "differs: $live_js"
fi

printf '\n'
if [ "$drift" = 0 ]; then echo "No drift."; else echo "Drift found."; fi
exit "$drift"
