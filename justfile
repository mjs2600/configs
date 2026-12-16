# Bootstrap with ./setup.py. Daily commands work from anywhere in this checkout.
set shell := ["bash", "-eu", "-o", "pipefail", "-c"]
set positional-arguments

default:
    @just --list --unsorted

# Inspect links and report tool paths without installing anything.
doctor:
    @python3 -B setup.py --check
    @./scripts/gen_aliases.py --check

# Link missing configs. Conflicts are left untouched.
links:
    ./setup.py --links

# Restore the configured tools, aliases and plugins.
sync:
    ./setup.py --sync

# Deliberately refresh the locks and upgrade managed tools and plugins.
update:
    ./setup.py --update

# Also upgrade Homebrew Core packages and casks on macOS.
tend: update brew-update

gen-aliases:
    ./scripts/gen_aliases.py

# Check both guides by default, or pass files to check prose and source comments.
prose *files:
    #!/usr/bin/env bash
    set -eu
    if [[ $# -eq 0 ]]; then
        set -- README.md SHORTCUTS.md
    fi
    harper-cli lint --user-dict-path .harper-dictionary.txt --format compact "$@"

# Run the suite or pass pytest a test path, filter, or other options.
test *args:
    uv run --with pytest python -m pytest "$@"
    ./scripts/gen_aliases.py --check

# Check the installer and tests with the same tools as the editors.
check: test
    ruff check setup.py scripts tests
    ruff format --check setup.py scripts tests
    ty check setup.py scripts tests

# Pick a config file, including new files that haven't been committed yet.
edit:
    #!/usr/bin/env bash
    set -euo pipefail
    file=$(git ls-files --cached --others --exclude-standard | \
        fzf --preview 'bat --color=always --style=plain -- {}')
    "${EDITOR:-nvim}" "$file"

brew-update:
    ./setup.py --update brew

mise-update:
    ./setup.py --update mise

nvim-update:
    mise exec -- python3 scripts/plugins.py --update nvim

emacs-update:
    mise exec -- python3 scripts/plugins.py --update emacs

emacs-mcp:
    mise exec -- python3 scripts/plugins.py --update copilot

# Reuse an existing daemon, starting one on demand.
emacs-daemon:
    mise exec -- emacsclient -a '' -e '(emacs-pid)'

tmux-update:
    mise exec -- python3 scripts/plugins.py --update tmux

fish-update:
    mise exec -- python3 scripts/plugins.py --update fish
