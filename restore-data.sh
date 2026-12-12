#!/usr/bin/env bash
# Restore personal data from the restic repo on the external WD disk.
# Needs: restic, the repository password, the WD disk connected (or RESTIC_REPOSITORY set).
# Existing files are never overwritten. ~/src/dwl is skipped (restore.sh clones it).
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
restic --no-lock snapshots --path "$HOME/Documents"
tmp=$(mktemp -d "$HOME/.restore.XXXXXX")
restic --no-lock restore latest --path "$HOME/Documents" \
    --target "$tmp" --exclude "$HOME/src/dwl" --exclude /mnt/data/archive
cp -a --update=none "$tmp$HOME/." "$HOME/"
echo "Restored into $HOME (existing files kept)."

# The archive lives on the data disk, restore it in place
archive=/mnt/data/archive
if [ -d "$archive" ] && [ -w "$archive" ]; then
  restic --no-lock restore "latest:$archive" --path "$archive" \
    --target "$archive" --overwrite never
  echo "Restored into $archive (existing files kept)."
else
  echo "Skipped $archive: directory missing or not writable." >&2
fi
