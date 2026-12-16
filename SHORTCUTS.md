# Shortcut Reference

[Shared keys](#shared-keys) · [Project commands](#project-commands) ·
[Markdown](#markdown) · [Obsidian](#obsidian) · [Files](#files-and-projects) ·
[Code](#code-and-git) · [Tests](#python-and-rust) · [Copilot](#copilot) ·
[Terminal](#terminal)

Open this guide with **`keys`** in Fish or Zsh, or **`Space f k`** in
Neovim or Spacemacs. Start in Normal mode and press keys in sequence.
For `Space s S`, press `Space`, then `s`, then `Shift+s`.

## Shared Keys

Use `Space` for editor commands and `,` for actions in the current language.
Pause after a prefix for hints. These shortcuts work in both editors.

| Action | Neovim and Spacemacs | Terminal |
| --- | --- | --- |
| Open the shortcut guide | `Space f k` | `keys` |
| Switch projects | `Space p p` | `cdproj` or `Ctrl-a Space` in tmux |
| Find a project file | `Space p f` | `fd` at the project root |
| Search project text | `Space p s` | `rg` at the project root |
| Review Git status | `Space g s` | `gs` |
| Choose a session or layout | `Space q S` | `tl` lists tmux sessions |
| Find a note by name | `Space f o` | `fd -e md . ~/Notes` |
| Search notes from Markdown | `, s o` | `rg pattern ~/Notes` |
| Jump to a Markdown heading | `, s s` | |
| Follow a link or find references | `gd`, `gr` | |
| Rename or review fixes | `F2`, `F4` | |
| Next or previous diagnostic | `]d`, `[d` | |
| Toggle wrapping or spelling in Markdown | `, u w`, `, u s` | |
| Run the nearest test | `, t t` | |
| Test the current file or module | `, t m` | |
| Test the suite | `, t a` | `just test` |
| Retry failed tests | `, t r` | |

In Spacemacs, `Space m` also works in place of `,`. For Python, use
`, t m` for the file and `, t r` for failures. The older Spacemacs
`, t f` retries failures, while Neovim’s `Space t f` runs the file.
In Rust, Spacemacs uses conventional Cargo targets and module paths.
Retries use the names of failed tests in this project’s last Nextest output.

For Copilot, try `Space a b` to toggle suggestions, `Space a q` to ask a
question, or `Space a R` to request a review. Select the passage first in
Spacemacs. Existing Spacemacs bindings take priority. The original
`Space $ $`, `Space $ p`, and `Space $ r` remain available there.

## Project Commands

In `~/Code`, a project’s own `justfile` takes priority. Otherwise, the
shared recipes run at the nearest Python or Rust project root.

| Command | Python | Rust |
| --- | --- | --- |
| `just test` | `pt` runs `pytest` | `cnt` runs Nextest |
| `just lint` | `plint` runs Ruff | `clint` runs Clippy |
| `just fmt` | `pfmt` runs Ruff | `cfmt` runs `rustfmt` |
| `just check` | `plint` then `pcheck` for Ruff and `ty` | `ccheck` checks all targets |
| `just coverage` | `pcov` runs `pytest-cov` | `ccov` runs `cargo llvm-cov` |
| `just run` | `ur` runs `uv run` | `cr` runs `cargo run` |

If both manifests share a directory, choose the language first.
For example, `just test --python -k parser` filters Python tests and
`just test --rust parser` filters Rust tests. Paths are relative to the
selected project root. Use `ct` for Cargo’s standard tests, including doc tests.

The editor sections below use Neovim keys. Use `Space s k` to search
shortcuts or `Space ?` to see mappings for the current buffer.

## Markdown

Marksman handles links in project docs. Obsidian handles links in
`~/Notes`. Harper checks prose in both.

| Keys | Action |
| --- | --- |
| `Space s s` | Jump to a heading in this document. |
| `Space s S` | Search headings and symbols across the workspace. |
| `gd` | Follow the link under the cursor. |
| `Ctrl-o`, `Ctrl-i` | Jump back, then forward. |
| `gr` | Find references to the current heading or symbol. |
| `]d`, `[d` | Jump to the next or previous diagnostic. |
| `F4` | Review fixes at the cursor, including Harper suggestions. |
| `Space s D` | List diagnostics in this file. |
| `Space u w` | Toggle wrapping for long paragraphs. |
| `Space u c` | Reveal or hide markup, including the targets of note links. |
| `Space u s` | Toggle Neovim’s spell checker. |
| `Space z` | Toggle distraction-free writing. |

## Obsidian

With `~/Notes` present, **`Space f o` finds a note by name** and
**`Space s o` searches the text of notes** from anywhere in Neovim.
Press `Enter` to open a result.

| Keys in a note | Action |
| --- | --- |
| `[[` in Insert mode | Start typing a note title to complete a link. |
| `#` in Insert mode | Start typing a tag to see matches. |
| `Ctrl-n`, `Ctrl-p` in Insert mode | Select the next or previous completion. |
| `Tab` or `Ctrl-y` in Insert mode | Accept the selected completion. |
| `Enter` | Follow a link, browse a tag, or cycle a checkbox. |
| `]o`, `[o` | Move to the next or previous link. |

Type a command and press `Enter`. Run `:Obsidian` to browse all commands.

| Command | Action |
| --- | --- |
| `:Obsidian new Reading list` | Create `reading-list.md`. A duplicate title gets a numbered suffix. |
| `:Obsidian today` | Open or create today’s daily note. |
| `:Obsidian toc` | Jump to a heading in this note. |
| `:Obsidian backlinks` | Find notes that link here. |
| `:Obsidian links` | Browse links in this note. |
| `:Obsidian tags` | Browse tags across the vault. |
| `:Obsidian open` | Open the current note in the Obsidian app. |
| `:Obsidian check` | Check the vault and plugin setup for problems. |

**Turn a passage into a note.** Select it in Visual mode and type
`:Obsidian extract_note` to move the text into a new note and leave a link.
To link a phrase to an existing note, select the phrase and use `:Obsidian link`.

## Files and Projects

| Keys | Action |
| --- | --- |
| `Space p p` or `Space f p` | Pick a project under `~/Code` or open `~/configs`. |
| `Space p f`, `Space p s` | Find files or search text from the Git root of the current file. |
| `Space Space` | Find a file among recent files and project matches. |
| `Space f f`, `Space f r` | Find files or browse recent files. |
| `Space ,` | Switch between open buffers. |
| `Space e`, `-` | Toggle the file explorer or open the parent directory in Oil. |
| `Space /` | Search file contents in the current directory. |
| `Space s w` | Search for the word under the cursor or the visual selection. |
| `Space s b`, `Space s B` | Search lines in this buffer or text across open buffers. |
| `Space s R` | Resume the last picker. |
| `Space q s`, `Space q S` | Restore the project session or choose a saved session. |
| `Space q d` | Skip saving this session on exit. |
| `Space n` | Review earlier notifications and warnings. |
| `Space .` | Open the Neovim configuration. |

## Code and Git

| Keys | Action |
| --- | --- |
| `gd`, `gr` | Jump to a definition or find references. |
| `gI`, `gy` | Find implementations or jump to the type definition. |
| `K`, `gs` | Show documentation or a function signature. |
| `F2`, `F4` | Rename a symbol or review code actions. |
| `Space F` | Format the file or a visual selection if supported. |
| `Space s d` | List diagnostics across the workspace. |
| `Space g g` | Open Lazygit. |
| `Space g s`, `Space g d` | Browse Git status or individual changes. |
| `Space g l`, `Space g f`, `Space g L` | Show history for the repository, file, or line. |

## Python and Rust

Neovim chooses `pytest` or Cargo Nextest based on the current file.

| Keys | Action |
| --- | --- |
| `Space t t`, `Space t f`, `Space t a` | Run the nearest test, the file, or the suite. |
| `Space t l`, `Space t r` | Repeat the last run or retry failures from this suite. |
| `Space t s`, `Space t o` | Toggle the summary or output panel. |
| `Space t w` | Start or stop watching the current test file. |
| `Space t x` | Stop tests, or stop coverage from its report. Watch mode stays on. |
| `Space t c` | Run coverage. Search the report with `/` and hide it with `q`. |
| `Space t d` | Debug the nearest test. |
| `Space a T` | Draft a question about a failed test. |

## Copilot

Select text in Visual mode to ask about that passage. With no selection,
the code prompts use the current buffer.

| Keys | Action |
| --- | --- |
| `Alt-/` in Insert mode | Request only Copilot suggestions. This also works in tmux. |
| `Space a b`, `Space a s` | Toggle suggestions for this buffer or check status. |
| `Space a a`, `Space a n`, `Space a h` | Toggle chat, start a chat, or resume a saved chat. |
| `Space a q`, `Space a e`, `Space a R` | Ask a question, get an explanation, or request a review. |
| `Space a x` | Ask about diagnostics on this line. |
| `Space a g`, `Space a c` | Draft a review or commit message from the staged diff. |
| `Space a f`, `Space a o`, `Space a d`, `Space a t` | Enable edits and shell commands to fix, optimize, document, or test code. |

## Terminal

Use `Alt-h`, `Alt-j`, `Alt-k`, and `Alt-l` to move left, down, up, and
right between Neovim splits and tmux panes. In Kitty on macOS, use Option
for Alt.

| tmux keys | Action |
| --- | --- |
| `Ctrl-a Space` | Pick a project and switch to its session. |
| `Ctrl-a g`, `Ctrl-a Tab` | Open Lazygit or switch to the last window. |
| `Ctrl-a -`, `Ctrl-a \|` | Split the pane below or to the right. |
| `Ctrl-a Esc` | Enter copy mode. Press `v` to start a selection and `y` to copy. |
| `Ctrl-a p`, `Ctrl-a r` | Paste the tmux buffer or reload the configuration. |

| Fish and Zsh | Action |
| --- | --- |
| `keys` | Open this guide in Neovim. |
| `cdproj` | Switch to a repository or worktree using the shared picker. |
| `cfg` | Pick a configuration file to edit. |
| `v README.md` | Open a Markdown file in Neovim. |
| `Ctrl-r` | Search command history. Enter puts the command at the prompt. |
| `gs`, `gd`, `gl` | Show Git status, changes, or history. |
| `pt`, `pcov` | Run `pytest` through `uv`, with coverage for `pcov`. |
| `cnt`, `ccov` | Run Cargo Nextest or collect workspace coverage. |
| `plint`, `pcheck`, `pfmt` | Lint, type-check, or format Python with Ruff and `ty`. |
| `clint`, `ccheck`, `cfmt` | Run Clippy, check Rust targets, or format the workspace. |
