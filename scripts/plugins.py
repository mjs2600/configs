"""Install missing editor and shell plugins. Only --update upgrades existing ones."""

from __future__ import annotations

import argparse
import hashlib
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FUNDLE_URL = "https://raw.githubusercontent.com/tuvistavie/fundle/v0.7.1/functions/fundle.fish"
FUNDLE_SHA256 = "d29135b1a9ee46dbee3a30aa9bd152bd666f2805ce735d85cc85e1f5918b02d5"
COPILOT_PACKAGES = [
    "@github/copilot-language-server",
    "@modelcontextprotocol/server-filesystem",
    "@modelcontextprotocol/server-sequential-thinking",
    "@cyanheads/git-mcp-server",
    "@kazuph/mcp-fetch",
]


def run(*args: str | Path) -> None:
    print("$", *args, flush=True)
    subprocess.run(args, cwd=ROOT, check=True)


def tmux(update: bool) -> None:
    scripts = ROOT / "tpm/bin"
    # TPM queries the server environment, even when called outside a session.
    plugin_dir = Path.home() / ".tmux/plugins"
    run(
        "tmux",
        "start-server",
        ";",
        "set-environment",
        "-g",
        "TMUX_PLUGIN_MANAGER_PATH",
        f"{plugin_dir}/",
    )
    run(scripts / "install_plugins")
    if update:
        run(scripts / "update_plugins", "all")


def fish(update: bool) -> None:
    if not shutil.which("fish"):
        print("Skipping Fish plugins (Fish unavailable).")
        return
    fundle = Path.home() / ".config/fish/functions/fundle.fish"
    if not fundle.exists():
        fundle.parent.mkdir(parents=True, exist_ok=True)
        data = subprocess.check_output(["curl", "-fsSL", FUNDLE_URL])
        if hashlib.sha256(data).hexdigest() != FUNDLE_SHA256:
            raise RuntimeError("Fundle checksum mismatch. The downloaded file was not installed.")
        with fundle.open("xb") as output:
            output.write(data)
    run("fish", "-c", "fundle install")
    if update:
        run("fish", "-c", "fundle update")


def nvim(update: bool) -> None:
    action = "update" if update else "restore"
    # Neovim can exit successfully even after an error in init.lua or a command.
    run("nvim", "--headless", f"+Lazy! {action}", "+if v:errmsg != '' | cquit | endif", "+qa")


def emacs(update: bool) -> None:
    if not shutil.which("emacs"):
        print("Skipping optional Spacemacs setup (Emacs unavailable).")
        return
    directory = Path.home() / ".emacs.d"
    if not directory.exists():
        run("git", "clone", "-b", "develop", "https://github.com/syl20bnr/spacemacs", directory)
    if not (directory / "core/core-spacemacs.el").is_file():
        print(f"Skipping unmanaged Emacs configuration at {directory}.")
        return
    if update and (directory / ".git").exists():
        run("git", "-C", directory, "pull", "--ff-only")

    org = Path.home() / "org"
    (org / "roam/journal").mkdir(parents=True, exist_ok=True)
    for name in ("inbox", "notes", "journal", "meetings", "elfeed"):
        path = org / f"{name}.org"
        if not path.exists():
            path.write_text(f"#+TITLE: {name.capitalize()}\n")
    flags = ["--eval", "(configuration-layer/update-packages t)"] if update else []
    run("emacs", "--batch", "-l", directory / "init.el", *flags)


def copilot(update: bool) -> None:
    packages = COPILOT_PACKAGES
    if not update:
        modules = Path(subprocess.check_output(["npm", "root", "-g"], text=True).strip())
        packages = [name for name in packages if not (modules / name / "package.json").is_file()]
    if packages:
        run("npm", "install", "-g", *packages)


PLUGINS = {"tmux": tmux, "fish": fish, "nvim": nvim, "emacs": emacs, "copilot": copilot}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--update", action="store_true")
    parser.add_argument("plugin", choices=PLUGINS, nargs="?")
    args = parser.parse_args()
    names = [args.plugin] if args.plugin else PLUGINS
    for name in names:
        PLUGINS[name](args.update)


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
