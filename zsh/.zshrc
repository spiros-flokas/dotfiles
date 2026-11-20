HISTFILE=~/.zsh_history
HISTISIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS
autoload -Uz compinit && compinit
PROMPT='%n@%m %~ %# '
