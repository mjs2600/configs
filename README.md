# Personal Dotfiles

I keep these settings in `~/configs` and projects in `~/Code`. The same
[mise configuration](mise.toml) supplies the command-line tools on Apple
silicon and on Linux (x86-64 and ARM64). Project settings in `mise.toml`
can override the defaults.

## Installation

Start with Git and Python 3.11 or newer. On macOS, install [Homebrew](https://brew.sh/)
in `/opt/homebrew`. On Linux, the installer uses `apt-get`, `dnf`, or `pacman`
and runs the package manager through `sudo` when needed.

```sh
git clone --recurse-submodules https://github.com/mjs2600/configs ~/configs
cd ~/configs
./setup.py --check
./setup.py
```

The first check reports missing links and tools on a new machine. It makes
no changes. The installer checks every destination in [`dirs.toml`](dirs.toml)
before creating links. If you want to keep a conflicting file, directory, or
symlink as a backup, run `./setup.py --backup`. It moves each conflict to a
sibling named `.bak`, `.bak.1`, and so on.

On macOS, review the [`Brewfile`](Brewfile) for desktop apps, fonts, and
Emacs+ 30. If Homebrew requests trust, review the formula and use
`brew trust --formula d12frosted/emacs-plus/emacs-plus@30` to grant it
just for that version. The installer never changes trust settings.

The installer sets up the locked tools, configures the editor and shell plugins,
and installs Copilot's npm tools. It clones Spacemacs only when
`~/.emacs.d` is absent and leaves existing Org files intact. Use
`./setup.py --sync` to skip OS packages on a machine with the prerequisites
already installed. Open a fresh shell after setup.

## Everyday Commands

Run `just` in this checkout to list the recipes.

| Command | Effect |
| --- | --- |
| `just doctor` | Check the links, tool paths, and generated aliases without changing them. |
| `just links` | Create missing links. Keep conflicts untouched. |
| `just sync` | Restore the locked mise tools and Neovim plugins, regenerate aliases, and install missing plugins. |
| `just update` | Refresh the mise lock and update the tools and plugins. |
| `just tend` | Also upgrade the listed Homebrew Core packages and casks on macOS. Emacs+ upgrades stay manual. |
| `just gen-aliases` | Regenerate both shell files after editing [`aliases.toml`](aliases.toml). |
| `just prose` | Check this README with Harper. Pass paths to check other files. |
| `just test` | Run offline tests with temporary home directories and check generated files. |

Review and commit [`mise.lock`](mise.lock) and [`lazy-lock.json`](lazy-lock.json)
after updates. The mise lock covers all three targets. Rust follows the
`stable` channel through `rustup`. Neovim reads its lock from this checkout
through the `init.lua` symlink.

## Shortcuts

| Where | Keys | Action |
| --- | --- | --- |
| Fish and Zsh | `cfg`, `zi`, `y` | Edit a configuration file from anywhere, jump to a frequent directory, or browse files with Yazi. |
| Fish and Zsh | `Ctrl-R` | Search local Atuin history. Enter puts the command at the prompt for review. |
| Fish and Zsh | `e`, `et` | Open a graphical or terminal Emacs frame. Start the daemon if needed. |
| tmux | `Ctrl-a Space` | Pick a Git repository or worktree in `~/Code`, or `~/configs`. Reuse its session. |
| tmux | `Ctrl-a g`, `Ctrl-a Tab`, `Ctrl-a r` | Open Lazygit, switch to the last window, or reload the configuration. |
| Neovim | `Space f p`, `Space g g` | Pick a project or open Lazygit. |
| Neovim | `Space q s`, `Space q S`, `Space q d` | Restore the current session, choose a session, or skip saving on exit. |

Fish attaches to tmux in interactive terminals. The project picker ranks
known directories with `zoxide`. The clipboard uses `pbcopy`, `wl-copy`
(Wayland), or `xclip` (X11) when available. The tmux paste buffer also
works over SSH. Continuum saves the tmux layout every 15 minutes.
Launching `nvim` without arguments restores the project session. Opening a
specific file takes precedence.

[Harper](https://writewithharper.com/docs/integrations/language-server)
checks prose in Markdown, Org, text, Git commit messages, and supported
source comments. Neovim and [both Emacs configurations](emacs/harper.el)
use `harper-ls`. In Emacs, it joins existing language servers in code
buffers. Use `F4` in Neovim or `M-x lsp-execute-code-action` in Emacs to
review fixes. For a terminal check, run `harper-cli lint FILE`. The
`just prose` recipe uses the same [project dictionary](.harper-dictionary.txt)
as the editors.

The [macOS launch agent](launchd/com.user.emacs.daemon.plist) is optional.
Its installation instructions are in the file. The shell shortcuts work
without it.
