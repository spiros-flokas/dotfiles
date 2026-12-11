#!/usr/bin/env bash
# Restore the post-install layer of this system from the dotfiles repo.
# Run as the normal user (not root) after the base install and first login.
#   ./restore.sh <stage>...      stages: packages system
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

log() { printf '\n==> %s\n' "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "run as a normal user, not root" >&2; exit 1; }

stage_packages() {
    log "pacman.conf: Color, multilib"
    sudo sed -i -E 's/^#(Color)$/\1/' /etc/pacman.conf
    sudo sed -i -E '/^#\[multilib\]$/{s/^#//;n;s/^#//}' /etc/pacman.conf
    log "System upgrade"
    sudo pacman -Syu
    log "Packages from pkglist.txt"
    sudo pacman -S --needed - < pkglist.txt
}

stage_system() {
    local f dst mode u uuid

    log "Files from system/ (boot/ is generated at install)"
    while IFS= read -r f; do
        dst=/${f#system/}
        mode=644
        case $dst in
            /etc/sudoers.d/*)
                mode=440
                sudo visudo -cf "$f" >/dev/null || { echo "bad sudoers file: $f" >&2; exit 1; }
                ;;
        esac
        sudo install -D -m "$mode" -o root -g root "$f" "$dst"
        echo "installed $dst ($mode)"
    done < <(find system -type f ! -path 'system/boot/*' | sort)
    sudo visudo -c

    log "Data disk in fstab"
    if [ -e /dev/disk/by-label/data ]; then
        if grep -q ' /mnt/data ' /etc/fstab; then
            echo "already in fstab"
        else
            uuid=$(lsblk -no UUID /dev/disk/by-label/data)
            sudo mkdir -p /mnt/data
            printf 'UUID=%s /mnt/data ext4 defaults,noatime,nofail,x-systemd.device-timeout=5s 0 2\n' "$uuid" \
                | sudo tee -a /etc/fstab >/dev/null
            echo "added /mnt/data ($uuid)"
        fi
    else
        echo "no disk labeled 'data': skipped"
    fi

    log "Enabled units (state/enabled-system.txt)"
    sudo systemctl daemon-reload
    while IFS= read -r u; do
        systemctl is-enabled --quiet "$u" 2>/dev/null && continue
        sudo systemctl enable "$u" || echo "WARN: could not enable $u" >&2
    done < state/enabled-system.txt
}

[ $# -gt 0 ] || { echo "usage: $0 <stage>... (stages: packages system)" >&2; exit 2; }
for s in "$@"; do
    declare -F "stage_$s" >/dev/null || { echo "unknown stage: $s" >&2; exit 2; }
    "stage_$s"
done
