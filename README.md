# Personal Dotfiles

I keep these settings in `~/configs` and projects in `~/Code`. The same
[mise configuration](mise.toml) supplies the command-line tools on Apple
silicon and on Linux (x86-64 and ARM64). Project settings in `mise.toml`
can override the defaults.

## Installation

Start with Git and Python 3.11 or newer. On macOS, install [Homebrew](https://brew.sh/)
in `/opt/homebrew`. On Linux, the installer uses `apt-get`, `dnf`, or `pacman`
and runs the package manager through `sudo` when needed.

Linux setup installs Fish by default and leaves your login shell unchanged.
`just doctor` requires Neovim and either Fish or Zsh. Emacs and
`emacsclient` are optional.

The installer uses your existing mise if it supports locked installs. Ubuntu may
ship an older version even after an APT upgrade. In that case, `just sync`
installs a [verified release](scripts/mise.py) at `~/.local/bin/mise`.
It leaves the system package and any existing local binary untouched.
Restart your shell afterward so Fish or Zsh picks up the new version.
On macOS, use `brew upgrade mise` if Homebrew's version is too old.

Fish loads [the local mise hook](mise-activate.fish) before `config.fish`
so the shell and its subprocesses use the same binary. If Fish reports
that `ty` or `cargo-nextest` is missing from the registry, run
`./setup.py --links` in `~/configs`, then `exec fish`.
Compare `mise --version` with `command mise --version` to verify the switch.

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
and installs Copilot's npm tools. It skips Fish plugins when Fish is absent.
If Emacs is installed, it clones Spacemacs only when `~/.emacs.d` is absent
and leaves existing Org files intact. Use `./setup.py --sync` to skip OS
packages on a machine with the prerequisites already installed, including
a laptop that uses only Zsh. Open a fresh shell after setup.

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
| `just prose` | Check this README and the shortcut reference with Harper. Pass paths to check other files. |
| `just test` | Run `pytest` through `uv` and check generated aliases. Pass filters such as `just test -k mixed`. |
| `just check` | Run the tests, Ruff’s lint and formatting checks, and `ty check`. |

Review and commit [`mise.lock`](mise.lock) and [`lazy-lock.json`](lazy-lock.json)
after updates. The mise lock covers all three targets. Rust follows the
`stable` channel through `rustup`. Neovim reads its lock from this checkout
through the `init.lua` symlink.

## Shortcuts

Open the [shortcut reference](SHORTCUTS.md) with `keys` in either shell or
`Space f k` in Neovim and Spacemacs. Run `just check` here to catch duplicate
Neovim mappings, outdated shortcuts and inconsistent shell aliases.

| Where | Keys | Action |
| --- | --- | --- |
| Fish and Zsh | `cfg`, `zi`, `y` | Edit a configuration file from anywhere, jump to a frequent directory, or browse files with Yazi. |
| Fish and Zsh | `Ctrl-R` | Search local Atuin history. Enter puts the command at the prompt for review. |
| Fish and Zsh | `e`, `et` | Open a graphical or terminal Emacs frame. Start the daemon if needed. |
| tmux | `Ctrl-a Space` | Pick a Git repository or worktree in `~/Code`, or `~/configs`. Reuse its session. |
| tmux | `Ctrl-a g`, `Ctrl-a Tab`, `Ctrl-a r` | Open Lazygit, switch to the last window, or reload the configuration. |
| Neovim and Spacemacs | `Space p p`, `Space p f`, `Space p s` | Switch projects, find files, or search project text. |
| Neovim | `Space q s`, `Space q S`, `Space q d` | Restore the current session, choose a session, or skip saving on exit. |

Fish attaches to tmux in interactive terminals. Both editors, tmux and the
`cdproj` shell command use the [same list](scripts/tmux-project.py) of
repositories and worktrees under `~/Code`, plus `~/configs`. The list uses
`fd` for discovery and `zoxide` for ranking. The clipboard uses `pbcopy`, `wl-copy`
(Wayland), or `xclip` (X11) when available. The tmux paste buffer also
works over SSH. Continuum saves the tmux layout every 15 minutes.
Launching `nvim` without arguments restores the project session. Opening a
specific file takes precedence.

Neovim uses `Space F` and the same formatter on save. It follows the
Spacemacs settings for Go (`goimports`), JavaScript, TypeScript, and JSON
(Prettier), and Terraform (`terraform fmt`). It prefers a project’s local
Prettier and falls back to the language server when a formatter is unavailable.

## Python and Rust

The installer links [shared recipes](projects.just) to `~/Code/justfile`.
Use [the same six commands](SHORTCUTS.md#project-commands) across projects.
Each project’s own `justfile` takes precedence.
The defaults use [the shell aliases](aliases.toml) and pass arguments
directly to the tools. They stop at Git boundaries. At a mixed root, use
`just test --python` or `just test --rust` to choose the suite.

Fish and Zsh share these shortcuts. Append arguments as usual, for example
`pt -k parser -x` to stop at the first failing test that matches `parser`.

| Action | Python | Rust |
| --- | --- | --- |
| Run | `ur` runs `uv run` | `cr` runs `cargo run` |
| Test | `pt` runs `pytest` through `uv` | `cnt` runs Cargo Nextest. Use `ct` for `cargo test`, including documentation tests. |
| Coverage | `pcov` runs `pytest-cov` and lists missed lines | `ccov` runs `cargo llvm-cov nextest --workspace` |
| Check types | `pcheck` runs `ty check` | `ccheck` runs `cargo check --all-targets` |
| Lint | `plint` runs `ruff check` | `clint` and `ccl` run `cargo clippy --all-targets` |
| Format | `pfmt` runs `ruff format` | `cfmt` runs `cargo fmt --all` |

Neovim and Emacs format on save and show the active environment or
toolchain in the status line. In a repository with both languages, Neovim
uses the current file to choose between `pytest` and Cargo Nextest.

| Neovim keys | Action |
| --- | --- |
| `Space F` | Format the file or a selection when the formatter supports it. |
| `F2`, `F4` | Rename a symbol or review code actions. |
| `Space t t`, `Space t f`, `Space t a` | Run the nearest test, file, or project suite. |
| `Space t l`, `Space t s` | Repeat the last run or toggle the test summary. |
| `Space t r` | Rerun only the failures from this suite’s last run, one at a time. |
| `Space t o` | Toggle the test output panel. |
| `Space t w` | Start or stop watching the current test file. Saving the file or a detected dependency reruns its tests. |
| `Space t x` | Stop this suite’s running tests and queued retries, or stop coverage from the report window. |
| `Space t c` | Run the suite with coverage. Search the report with `/` and hide it with `q`. |
| `Space t d` | Debug the nearest test with Python’s `pdb` or the Rust debugger. |
| `Space a T` | Draft a question about a failure from the last run of the current suite. |

Start watch mode in a test file once the language server is ready.
Stopping a run leaves the watcher active. Use `Space t w` again to turn it off.
Coverage opens a separate terminal and leaves the last Neotest results intact.
Use `, t t`, `, t m`, `, t a`, and `, t r` in either editor for the nearest
test, the current file or module, the suite, and failed tests.

### Python

Use `uv sync` in a project to create its `.venv`. The shell and editors
share the versions of `uv`, Ruff, and `ty` in the [mise lock file](mise.lock).
When creating environments, `uv` prefers the Python on your path if it satisfies
the project’s requirements.

Both editors use the project’s `.venv` for `ty`. Ruff lints Python and sorts
imports when formatting a file. The save hooks leave other fixes for review.
Spacemacs runs its `pytest` commands through `uv`. In Neovim, `Space t d`
starts the nearest test with `pytest --pdb` to debug a failure. The first
test or coverage run may need network access to populate the `uv` cache.

### Rust

Use `just sync` to install the tools and `just mise-update` to refresh
the stable channel. A project’s `rust-toolchain.toml` or `rust-toolchain`
selects its own compiler. Run `rustup show active-toolchain` in the project
to check which one Cargo will use.

Neovim and Emacs use `rust-analyzer` with Clippy diagnostics and run
`rustfmt` on save. The stable toolchain includes `rust-src` for navigating
the standard library and `llvm-tools` for coverage. For a pinned compiler,
run `rustup component add rust-analyzer rust-src clippy rustfmt llvm-tools`
in the project to get matching tools.

Nextest opens the selected test in `rust-lldb` when LLDB is available,
otherwise it uses `rust-gdb`. Set a breakpoint and type `run` to start.

## Copilot

In Neovim, use `Alt-/` in insert mode to request only Copilot
suggestions. `Space a b` toggles them for one buffer. In Spacemacs, Tab
accepts a visible suggestion and otherwise keeps its usual behavior.
Both editors skip automatic suggestions for common credential files,
including `.env`, `.env.local`, and private keys.

Neovim chat starts with tools for reading and searching. Select code
before asking to share just the selection. In normal mode, the code
shortcuts use the current buffer. Review drafts for sensitive data
before sending them.

| Neovim keys | Action |
| --- | --- |
| `Space a q`, `Space a e`, `Space a R` | Ask a question, explain code, or review it. |
| `Space a f`, `Space a o`, `Space a d`, `Space a t` | Enable editing and shell tools to fix, optimize, document, or test code. |
| `Space a x`, `Space a T` | Draft a question about diagnostics on this line or a failed test from the last run. |
| `Space a g`, `Space a c` | Draft a review or commit message using only the staged diff. |
| `Space a h` | Resume a chat saved with `/save`. |

## Writing

[Harper](https://writewithharper.com/docs/integrations/language-server)
checks prose in Markdown, Org, text, Git commit messages, and supported
source comments. Neovim and [both Emacs configurations](emacs/harper.el)
use `harper-ls`. In Emacs, it joins existing language servers in code
buffers. Use `F4` in Neovim or `M-x lsp-execute-code-action` in Emacs to
review fixes. For a terminal check, run `harper-cli lint FILE`. The
`just prose` recipe uses the same [project dictionary](.harper-dictionary.txt)
as the editors.

### Markdown in Neovim

In project documentation, Marksman completes links and checks their targets.
In Neovim and Spacemacs, use `gd` to follow a link, `gr` to find references,
and `, s s` to jump to a heading. Long paragraphs wrap on screen without
changing the file. Both editors offer code actions with `F4`.

Neovim treats [`~/Notes`](lua/plugins/notes.lua) and its subfolders as one
Obsidian vault. Obsidian handles links and headings there, and Harper keeps
checking prose. Neovim leaves note metadata and phone sync alone. If the
folder is missing, Neovim skips Obsidian.

| Neovim keys or command | Action |
| --- | --- |
| `Space f o`, `Space s o` | Find a note by name or search its contents from anywhere. |
| `:Obsidian new Reading list` | Create a note with a filename based on the title. |
| `[[`, `#` | Complete note links or tags while typing in a note. |
| `Enter` | Follow a link or toggle a checkbox in a note. |
| `:Obsidian backlinks` | Find notes that link to the current note. |

## Emacs on macOS

The [macOS launch agent](launchd/com.user.emacs.daemon.plist) is optional.
Its installation instructions are in the file. The shell shortcuts work
without it.
