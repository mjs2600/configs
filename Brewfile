# macOS-only packages.
# Cross-platform CLI tools live in mise.toml so they install identically on
# Linux too.

# Bootstraps everything else
brew "mise"
brew "fish"

# System integration / things mise can't (or shouldn't) provide
brew "keychain"

# macOS utilities
brew "autossh"
brew "datasette"
brew "iredis"
brew "jc"
brew "litecli"
brew "ncspot"
brew "redis"
brew "sqlite"

cask "1password"
cask "1password-cli"
cask "font-jetbrains-mono-nerd-font"
cask "font-juliamono"
cask "karabiner-elements"
cask "kitty"
cask "firefox"
cask "logseq"
cask "racket"
cask "signal"
cask "spotify"
cask "rectangle"

# --- Emacs (Spacemacs daemon) -------------------------------------------
# emacs-plus gives us a recent native-comp build with a usable .app bundle.
tap "d12frosted/emacs-plus"
brew "d12frosted/emacs-plus/emacs-plus@30", args: ["with-imagemagick", "with-mailutils"], link: true

# Tools the Emacs config relies on.
brew "coreutils"   # gls for dired --group-directories-first
brew "mu"          # mu4e mail indexer
brew "isync"       # mbsync for IMAP
brew "pandoc"      # org export, markdown
brew "poppler"     # pdf-tools rendering
brew "aspell"      # manual spelling commands, Harper handles live feedback
