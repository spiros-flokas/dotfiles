# Dotfiles / Arch Linux environment

Personal Arch Linux setup (dwl, Wayland). Goal: performant, minimal, reliable, keyboard-driven.

## Repo layout
- Configs are managed with GNU Stow. Each top-level folder is a stow package: brave, dwl, foot, fuzzel, mako, matugen, nvim, portal, zsh.
- Inside a package the structure mirrors $HOME. Example: brave/.config/brave-origin-flags.conf is symlinked to ~/.config/brave-origin-flags.conf.
- Edit files inside the repo only. Never edit through the symlinks in ~ and never replace a symlink with a regular file.
- system/ holds copies of files from /etc and /boot. It is NOT a stow package. Files are copied manually with sudo.
- pkglist.txt (official repos) and aurlist.txt (AUR). Shell aliases: nativelist, foreignlist.
- dwl is a separate repo, local at ~/src/dwl. Build: cp config.def.h config.h && make && sudo make install. Warning: this overwrites config.h.
- RESTORE.md: restore procedure for a clean disk. Status: proposed, not tested end to end.

## Principles
- Simplicity and maintainability over clever or fragile solutions.
- Prefer official repos and native Arch packages over AUR.
- Avoid unnecessary services, dependencies and software.
- Systemd unless there is a concrete reason otherwise.
- Do not optimize blindly: measure first.
- Follow current ArchWiki. Verify anything that may have changed.

## Working rules
- Small, incremental changes. One change at a time, then test.
- Ask before assuming hardware or configuration.
- Always run `stow -n -v <package>` (dry run) before a real stow, restow or unstow.
- Never run `sudo`, `pacman`, or anything touching partitions, bootloader or services without explicit approval. Explain destructive commands first.
- Never copy from system/ into /etc or /boot without explicit approval. Show a diff first.
- Do not edit files outside this repo unless asked.
- Do not read ~/.ssh, ~/.gnupg or other credential files.
- Distinguish proposed, tested and confirmed configurations. Do not mark something confirmed unless it was actually tested.
- Challenge unnecessary complexity. Say when a suggestion is a bad idea.
- Separate facts from opinions and personal preference. Say when a conclusion is inferred and not verified.

## Git
- Small commits, one logical change each, with a short descriptive message.
- Never commit secrets, tokens or machine-specific private data.
- Do not push without being asked.

## Style
- Reply in Greek. Concise, plain, action-oriented. No emoji, no tables.
- Keep config files minimal and commented only where the reason is non-obvious.
