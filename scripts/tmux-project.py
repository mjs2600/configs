#!/usr/bin/env python3
"""Share a ranked list of Git projects with tmux, editors and shells."""

from __future__ import annotations

import argparse
import hashlib
import re
import shutil
import subprocess
from pathlib import Path


def projects(home: Path) -> list[Path]:
    """Find both .git directories and worktree .git files."""
    root = home / "Code"
    found = set()
    if root.is_dir():
        markers = subprocess.check_output(
            [
                "fd",
                "--hidden",
                "--glob",
                ".git",
                "--prune",
                "--max-depth",
                "4",
                "--type",
                "directory",
                "--type",
                "file",
                str(root),
            ],
            text=True,
        )
        found.update(Path(marker).parent for marker in markers.splitlines())
    if (home / "configs").is_dir():
        found.add(home / "configs")

    # Rank known projects first, keeping newly cloned repos discoverable.
    if not shutil.which("zoxide"):
        return sorted(found)
    recent = subprocess.run(
        ["zoxide", "query", "--list"], check=False, capture_output=True, text=True
    )
    ranks = {Path(path): i for i, path in enumerate(recent.stdout.splitlines())}
    return sorted(found, key=lambda path: (ranks.get(path, len(ranks)), path))


def session_name(relative: str) -> str:
    # tmux reserves dots and colons. Distinguish repos with the same basename.
    label = re.sub(r"[^a-zA-Z0-9_-]+", "-", Path(relative).name).strip("-")
    suffix = hashlib.sha256(relative.encode()).hexdigest()[:8]
    return f"{label or 'project'}-{suffix}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("client", nargs="?", help="tmux client")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--list", action="store_true", help="Print absolute project paths")
    modes.add_argument("--pick", action="store_true", help="Print the selected path")
    args = parser.parse_args()
    home = Path.home()
    choices = {str(path.relative_to(home)): path for path in projects(home)}
    if args.list:
        for path in choices.values():
            print(path)
        return
    if not choices:
        raise SystemExit("No projects found under ~/Code.")
    result = subprocess.run(
        ["fzf", "--prompt=Project > ", "--no-multi"],
        check=False,
        input="\n".join(choices),
        stdout=subprocess.PIPE,
        text=True,
    )
    if result.returncode in (1, 130):
        return
    result.check_returncode()
    selected = result.stdout.rstrip("\n")
    if args.pick:
        print(choices[selected])
        return
    name = session_name(selected)
    target = f"={name}"
    exists = subprocess.run(
        ["tmux", "has-session", "-t", target], check=False, stderr=subprocess.DEVNULL
    )
    if exists.returncode:
        subprocess.run(
            ["tmux", "new-session", "-d", "-s", name, "-c", choices[selected]], check=True
        )

    client = ["-c", args.client] if args.client else []
    subprocess.run(["tmux", "switch-client", *client, "-t", target], check=True)


if __name__ == "__main__":
    main()
