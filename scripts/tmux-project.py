#!/usr/bin/env python3
"""Select a Git project under ~/Code and switch to its tmux session."""

from __future__ import annotations

import hashlib
import re
import subprocess
import sys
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
    home = Path.home()
    choices = {str(path.relative_to(home)): path for path in projects(home)}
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
    name = session_name(selected)
    target = f"={name}"
    exists = subprocess.run(
        ["tmux", "has-session", "-t", target], check=False, stderr=subprocess.DEVNULL
    )
    if exists.returncode:
        subprocess.run(
            ["tmux", "new-session", "-d", "-s", name, "-c", choices[selected]], check=True
        )

    args = ["-c", sys.argv[1]] if len(sys.argv) > 1 else []
    subprocess.run(["tmux", "switch-client", *args, "-t", target], check=True)


if __name__ == "__main__":
    main()
