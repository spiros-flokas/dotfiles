#!/usr/bin/env bash
# Restore the post-install layer of this system from the dotfiles repo.
# Run as the normal user (not root) after the base install and first login.
#   ./restore.sh <stage>...      stages: packages system dwl dotfiles desktop firefox shell
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
repo=$PWD

log() { printf '\n==> %s\n' "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "run as a normal user, not root" >&2; exit 1; }

# Stow packages = top-level directories that are not packages excluded here.
stow_packages() {
    find . -mindepth 1 -maxdepth 1 -type d ! -name '.*' \
        ! -name system ! -name state ! -name firefox -printf '%f\n' | sort
}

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

stage_dwl() {
    local src=$HOME/src/dwl
    log "dwl: clone, build, install"
    mkdir -p "$HOME/src"
    [ -d "$src" ] || git clone https://github.com/spiros-flokas/dwl "$src"
    git -C "$src" switch spiros
    git -C "$src" remote get-url upstream >/dev/null 2>&1 \
        || git -C "$src" remote add upstream https://codeberg.org/dwl/dwl
    [ -f "$src/config.h" ] || cp "$src/config.def.h" "$src/config.h"
    make -C "$src" clean
    make -C "$src"
    sudo make -C "$src" install
    if ldd /usr/local/bin/dwl | grep 'not found'; then
        echo "dwl is missing libraries" >&2
        exit 1
    fi
}

stage_dotfiles() {
    local pkgs
    log "Directories (pre-created so that stow links files, not whole directories)"
    mkdir -p ~/.config/dms ~/.config/xdg-desktop-portal ~/.local/bin ~/Pictures/Wallpapers ~/Pictures/screenshots
    pkgs=$(stow_packages)
    log "Stow (dry run)"
    stow -d "$repo" -t "$HOME" -n -v $pkgs
    log "Stow"
    stow -d "$repo" -t "$HOME" $pkgs
    # Written by DMS on first start, not in git. hyprland.lua needs it to exist.
    touch ~/.config/hypr/dms/colors.lua
}

stage_desktop() {
    log "User units for Hyprland and DMS"
    dms systemd enable --compositor hyprland
    systemctl --user enable hypridle.service
    # DMS owns notifications, mako must not start through D-Bus
    systemctl --user mask mako.service
}

stage_firefox() {
    local src profile
    log "Firefox user.js"
    src=$(find "$repo/firefox" -name user.js | head -n1)
    profile=$(find "$HOME/.config/mozilla/firefox" -maxdepth 1 -name '*.default-release' 2>/dev/null | head -n1)
    if [ -z "$profile" ]; then
        echo "No Firefox profile yet: start Firefox once, close it, then run: $0 firefox" >&2
        exit 1
    fi
    ln -sf "$src" "$profile/user.js"
    echo "linked $profile/user.js"
}

stage_shell() {
    log "Login shell: zsh"
    sudo chsh -s /usr/bin/zsh "$USER"
    echo "Done. Reboot, then log in on tty1."
}

[ $# -gt 0 ] || { echo "usage: $0 <stage>... (stages: packages system dwl dotfiles desktop firefox shell)" >&2; exit 2; }
for s in "$@"; do
    declare -F "stage_$s" >/dev/null || { echo "unknown stage: $s" >&2; exit 2; }
    "stage_$s"
done
