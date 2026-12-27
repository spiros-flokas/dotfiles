#!/usr/bin/env bash
# Restore personal data from the restic repo on the external WD disk.
# Needs: restic, the repository password, the WD disk connected (or RESTIC_REPOSITORY set).
# Existing files are never overwritten. ~/dotfiles, ~/src/kwm and ~/src/kwim are skipped (already cloned).
set -euo pipefail

uuid=52a3d7cb-2935-4aef-b5a7-faafc7681580
dev=/dev/disk/by-uuid/$uuid
pw=$HOME/.config/restic/password
mounted_here=0
tmp=

[ "$(id -u)" -ne 0 ] || { echo "run as a normal user, not root" >&2; exit 1; }

cleanup() {
    [ -z "$tmp" ] || rm -rf -- "$tmp"
    if [ "$mounted_here" = 1 ]; then
        udisksctl unmount -b "$dev" >/dev/null || true
    fi
}
trap cleanup EXIT

if [ ! -f "$pw" ]; then
    install -d -m 700 "$(dirname "$pw")"
    read -rsp "restic repository password: " p
    echo
    ( umask 077; printf '%s\n' "$p" > "$pw" )
fi
export RESTIC_PASSWORD_FILE=$pw

if [ -z "${RESTIC_REPOSITORY:-}" ]; then
    [ -b "$dev" ] || { echo "WD disk not connected" >&2; exit 1; }
    if ! findmnt -rn "$dev" >/dev/null; then
        udisksctl mount -b "$dev" -o ro >/dev/null
        mounted_here=1
    fi
    export RESTIC_REPOSITORY="$(findmnt -rno TARGET "$dev")/restic-repo"
fi

echo "Repository: $RESTIC_REPOSITORY"
restic --no-lock snapshots --path "$HOME"
tmp=$(mktemp -d "$HOME/.restore.XXXXXX")
restic --no-lock restore latest --path "$HOME" \
    --target "$tmp" --exclude "$HOME/dotfiles" \
    --exclude "$HOME/src/kwm" --exclude "$HOME/src/kwim" \
    --exclude /mnt/data
# cp refuses to put a folder over a Stow symlink. It still copies everything else,
# so go on to the archive and report the failure at the end.
rc=0
cp -a --update=none "$tmp$HOME/." "$HOME/" || rc=$?
echo "Restored into $HOME (existing files kept)."

# These live on the data disk, restore them in place
for dir in /mnt/data/archive /mnt/data/Software/Linux/Arch_Setup; do
    if mountpoint -q /mnt/data && mkdir -p "$dir" && [ -w "$dir" ]; then
        restic --no-lock restore "latest:$dir" --path "$dir" \
            --target "$dir" --overwrite never
        echo "Restored into $dir (existing files kept)."
    else
        echo "Skipped $dir: /mnt/data not mounted or not writable." >&2
    fi
done

if [ "$rc" -ne 0 ]; then
    echo "WARNING: some items were not copied, see the cp errors above." >&2
    echo "'cannot overwrite non-directory' is expected for folders linked by Stow." >&2
fi
exit "$rc"
