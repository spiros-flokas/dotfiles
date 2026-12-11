#!/usr/bin/env bash
# Restore the post-install layer of this system from the dotfiles repo.
# Run as the normal user (not root) after the base install and first login.
#   ./restore.sh <stage>...      stages: packages
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

log() { printf '\n==> %s\n' "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "run as a normal user, not root" >&2; exit 1; }

stage_packages() {
log "pacman.conf: Color, multilib"
sudo sed -i -E 's/^#(Color)$/\1/' /etc/pacman.conf
sudo sed -i -E 's/^#\[Multilib\]$/{s/^#//;n;s/^#//}' /etc/pacman.conf
log "System upgrade"
sudo pacman -Syu
log "Packages from pkglist.txt"
sudo pacman -S --needed - < pkglist.txt
}

[ $# -gt 0 ] || { echo "usage: $0 <stage>... (stages: packages)" >&2; exit 2; }
for s in "$@"; do
declare -F "stage_$s" >/dev/null || { echo "unknown stage: $s" >&2; exit 2; }
"stage_$s"
done
