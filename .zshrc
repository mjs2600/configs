# Establish the base PATH before mise activates project tools.
typeset -U path
path=("$HOME/.local/bin" "$HOME/.config/emacs/bin" "$HOME/.cargo/bin" $path)
if [[ $OSTYPE == darwin* ]]; then
  for bin in /opt/homebrew/bin /opt/homebrew/opt/llvm/bin; do
    [[ -d $bin ]] && path=("$bin" $path)
  done
fi
[[ -f "$HOME/.ghcup/env" ]] && source "$HOME/.ghcup/env"
if (( $+commands[mise] )); then
  eval "$(mise activate zsh)"
fi

export EDITOR=nvim
export VISUAL="$EDITOR"
if (( $+commands[delta] )); then
  export GIT_PAGER="${GIT_PAGER:-delta}"
fi

# Oh My Zsh is optional. Initialize completion exactly once in either case.
fpath+=("$HOME/.zfunc")
export ZSH="$HOME/.oh-my-zsh"
if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
  ZSH_THEME="robbyrussell"
  (( $+commands[starship] )) && ZSH_THEME=""
  zstyle ':omz:update' mode disabled
  zstyle ':omz:plugins:ssh-agent' agent-forwarding yes
  plugins=(1password docker gh git gitignore npm python rsync rust ssh ssh-agent sudo)
  source "$ZSH/oh-my-zsh.sh"
else
  autoload -Uz compinit
  compinit
fi

if (( $+commands[harness] )); then
  source <(harness completion zsh)
  alias h=harness
  compdef h=harness
fi

(( $+commands[fzf] )) && source <(fzf --zsh)
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
(( $+commands[starship] )) && eval "$(starship init zsh)"
# Atuin owns Ctrl-R. Keep fzf's file and directory shortcuts.
(( $+commands[atuin] )) && eval "$(atuin init zsh)"
[[ -r "$HOME/aliases.sh" ]] && source "$HOME/aliases.sh"

function cdproj() {
  local directory
  directory=$("$HOME/.tmux/project" --pick) || return
  if [[ -n "$directory" ]]; then
    builtin cd -- "$directory"
  fi
}
