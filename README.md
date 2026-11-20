# dotfiles

Stow packages: sway zsh foot mako nvim

Restore (after a basic Arch installation; see DECISIONS.md in the project):
1. sudo pacman -S --needed - < pkglist.txt
2. mkdir -p ~/.local/bin ~/.config/nvim
3. git clone git@github.com:spiros-flokas/dotfiles.git ~/dotfiles
4. cd ~/dotfiles && stow sway zsh foot mako nvim

Notes:
- The SSH key is not in the repo: restore it from restic or create a new key on Github.
- The /etc files (loader,networkd,resolved,zram,fstab) are not here: restore them from restic.
- pkglist.txt is updated with: pacman-Qqen > pkglist.txt
