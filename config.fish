fish_add_path --path --append $HOME/.cabal/bin $HOME/.ghcup/bin
if test (uname) = Darwin
    # Homebrew may have activated mise already. Keep active tools first.
    fish_add_path --path --append /opt/homebrew/bin $HOME/.local/bin
else
    # Match Zsh and setup when Ubuntu ships an older mise.
    fish_add_path --path --move --prepend $HOME/.local/bin
end
if command -q mise; and not functions -q __mise_env_eval
    mise activate fish | source
end
set -gx EDITOR nvim
set -gx VISUAL $EDITOR
set -q GHCUP_INSTALL_BASE_PREFIX; or set -gx GHCUP_INSTALL_BASE_PREFIX $HOME

# Keep the plugin list available to the noninteractive installer.
if functions -q fundle
    if test -d $HOME/.ssh; and not command -q keychain
        fundle plugin 'danhper/fish-ssh-agent'
    end
    fundle plugin 'jethrokuan/fzf'
    fundle plugin 'oh-my-fish/plugin-rustup'
    fundle plugin 'oh-my-fish/plugin-python'
    fundle plugin 'derekstavis/fish-neovim'
    fundle plugin 'belltoy/plugin-mix'
    fundle plugin 'belltoy/plugin-iex'
    fundle plugin 'oh-my-fish/plugin-cd'
    test -f /etc/arch-release; and fundle plugin 'oh-my-fish/plugin-archlinux'
end

status is-interactive; or return 0

# Start the agent before tmux so panes inherit its environment.
if command -q keychain
    set -l keys
    test -f $HOME/.ssh/id_rsa; and set -a keys $HOME/.ssh/id_rsa
    set -l gpg_key 0B28528DFC618532A82411F872382B4C2A2D9393
    if test -d $HOME/.gnupg; and command -q gpg; and gpg --list-secret-keys $gpg_key &>/dev/null
        set -a keys $gpg_key
    end
    if test (count $keys) -gt 0
        keychain --agents "gpg,ssh" $keys &>/dev/null
        for file in $HOME/.keychain/*-fish
            test -f $file; and source $file
        end
    end
end

if test -z "$TMUX"; and test -z "$INSIDE_EMACS"; and command -q tmux
    set -l session local
    if test -n "$SSH_CONNECTION"
        set session (hostname -s)
    end
    exec tmux new-session -A -s "$session"
end

functions -q fundle; and fundle init
command -q delta; and not set -q GIT_PAGER; and set -gx GIT_PAGER delta
command -q starship; and starship init fish | source
command -q zoxide; and zoxide init fish | source
# Load after fzf so Ctrl-R searches Atuin in both shells.
command -q atuin; and atuin init fish | source
test -f $__fish_config_dir/aliases.fish; and source $__fish_config_dir/aliases.fish

function cdproj --description 'Switch to a project'
    set -l directory ($HOME/.tmux/project --pick)
    or return
    if test -n "$directory"
        cd -- "$directory"
    end
end
