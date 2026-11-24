export EDITOR=nvim

HISTFILE=~/.zsh_history
HISTISIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS
autoload -Uz compinit && compinit
PROMPT='%n@%m %~ %# '

alias nativelist='pacman -Qqen > ~/dotfiles/pkglist.txt'
alias foreignlist='pacman -Qqem > ~/dotfiles/aurlist.txt'
alias restic-root='sudo restic -r /mnt/wd/restic-repo --password-file /root/restic-password'

bindkey '^[[3~' delete-char
bindkey '^[[H' beginning-of-line
bindkey '^[[1~' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[4~' end-of-line

source /usr/share/fzf/key-bindings.zsh
source /usr/share/fzf/completion.zsh


