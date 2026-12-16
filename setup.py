#!/usr/bin/env python3
"""Bootstrap this computer, restore its configs, or check them without changes."""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

from scripts import links, mise

ROOT = Path(__file__).resolve().parent
LOCK_PLATFORMS = "macos-arm64,linux-x64,linux-arm64"
LINUX_PACKAGES = ["git", "curl", "fish", "unzip", "gdb"]
LINUX_INSTALLERS = {
    "apt-get": ["install", "-y", "build-essential"],
    "dnf": ["install", "-y", "gcc", "gcc-c++", "make"],
    "pacman": ["-S", "--needed", "--noconfirm", "base-devel"],
}


def run(*args: str) -> None:
    print("$", *args, flush=True)
    subprocess.run(args, cwd=ROOT, check=True)


def doctor() -> bool:
    # Avoid invoking executables through shims. Some install tools on demand.
    required = [
        "git",
        "mise",
        "just",
        "nvim",
        "tmux",
        "deno",
        "npm",
        "python3",
        "ruff",
        "ty",
        "uv",
        "rustup",
        "rustc",
        "cargo",
        "cargo-clippy",
        "cargo-llvm-cov",
        "cargo-nextest",
        "rustfmt",
        "rust-analyzer",
        "bat",
        "rg",
        "fd",
        "fzf",
        "zoxide",
        "starship",
        "atuin",
        "delta",
        "lazygit",
        "yazi",
        "harper-ls",
        "harper-cli",
        "marksman",
    ]
    if sys.platform == "darwin":
        required.append("brew")

    shells = ["fish", "zsh"]
    optional = ["emacs", "emacsclient"]
    paths = {tool: shutil.which(tool) for tool in required + shells + optional}
    for tool, path in paths.items():
        if path:
            print(f"{tool:12} {path}")

    # Keep failures together above the final error from just.
    missing = [tool for tool in required if not paths[tool]]
    if not any(paths[shell] for shell in shells):
        missing.append("fish or zsh")
    links_ok = links.reconcile(check=True)
    if not links_ok:
        print("Check the paths above. Run ./setup.py --links to create missing links.")
    if missing:
        print("Missing from PATH:", ", ".join(missing))
    return links_ok and not missing


def install_packages() -> None:
    if sys.platform == "darwin":
        if not shutil.which("brew"):
            raise RuntimeError("Install Homebrew from https://brew.sh before bootstrapping.")
        run("brew", "bundle", "--file=Brewfile", "--no-upgrade")
        return

    if sys.platform.startswith("linux"):
        for manager, args in LINUX_INSTALLERS.items():
            if shutil.which(manager):
                prefix = [] if os.geteuid() == 0 else ["sudo"]
                run(*prefix, manager, *args, *LINUX_PACKAGES)
                return
    raise RuntimeError(
        "No supported package manager. Install prerequisites and run ./setup.py --sync."
    )


def update_brew() -> None:
    if sys.platform != "darwin":
        return
    install_packages()
    # A general upgrade follows the old emacs-plus alias to a new major release.
    # Upgrade only the declared Core formulae and casks. Keep Emacs+ manual.
    for kind in ("--formula", "--cask"):
        names = subprocess.check_output(
            ["brew", "bundle", "list", kind, "--file=Brewfile"], cwd=ROOT, text=True
        ).splitlines()
        packages = [name for name in names if "/" not in name or name.startswith("homebrew/core/")]
        if packages:
            run("brew", "upgrade", kind, *packages)


def sync_mise(*, update: bool) -> None:
    mise.ensure_mise(update=update)
    if update:
        run("mise", "lock", "--global", "--bump", "--platform", LOCK_PLATFORMS)
    run("mise", "install", "--locked")
    if update:
        # The rolling channel keeps the same name in the lock between releases.
        run("mise", "upgrade", "--global", "rust")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="Report missing tools and bad links.")
    mode.add_argument("--links", action="store_true", help="Only create missing links.")
    mode.add_argument(
        "--sync", action="store_true", help="Restore tools and plugins without OS installs."
    )
    mode.add_argument(
        "--update",
        nargs="?",
        const="tools",
        choices=["tools", "mise", "brew"],
        help="Upgrade shared tools and plugins, or select mise or brew alone.",
    )
    parser.add_argument(
        "--backup", action="store_true", help="Move conflicting targets to numbered .bak files."
    )
    args = parser.parse_args()
    if args.check and args.backup:
        parser.error("--check cannot be combined with --backup")

    if args.check:
        return 0 if doctor() else 1
    if args.update == "brew":
        update_brew()
        return 0

    if args.update == "mise":
        sync_mise(update=True)
        return 0

    if not args.links and not (ROOT / "tpm/tpm").is_file():
        run("git", "submodule", "update", "--init", "--recursive")
    if not args.links:
        run(sys.executable, "scripts/gen_aliases.py")
    if not links.reconcile(backup=args.backup):
        print("Resolve the reported issues. Use --backup for conflicting targets.", file=sys.stderr)
        return 1
    if args.links:
        return 0

    if not args.update and not args.sync:
        install_packages()

    sync_mise(update=bool(args.update))
    # A fresh install has no active mise shell. Pass the environment to every plugin.
    flags = ["--update"] if args.update else []
    run("mise", "exec", "--", "python3", "scripts/plugins.py", *flags)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
