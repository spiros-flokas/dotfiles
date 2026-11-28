# dotfiles

Stow packages: sway zsh foot mako nvim dwl river waybar

Restore: see RESTORE.md.

Notes:
Backup (restic), files in system/ (not a stow package):
- restic-backup -> /usr/local/bin (chmod 755)
- restic-backup.service, restic-backup.timer -> /etc/systemd/system
- sudo systemctl daemon-reload && sudo systemctl enable --now restic-backup.timer
- Prerequisites: the restic package, an fstab entry for /mnt/wd (see DECISIONS.md in the project), /root/restic-password (the password from the password manager, chmod 600).
