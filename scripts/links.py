"""Inspect the entire symlink map before writing anything."""

from __future__ import annotations

import tomllib
from collections.abc import Iterator
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def destinations() -> Iterator[tuple[Path, Path]]:
    with (ROOT / "dirs.toml").open("rb") as manifest:
        directories = tomllib.load(manifest)
    for directory, entries in directories.items():
        for entry in entries:
            if isinstance(entry, str):
                source, name = entry, Path(entry).name
            else:
                source, name = entry["src"], entry["dst"]
            yield ROOT / source, Path(directory).expanduser() / name


def backup_path(path: Path) -> Path:
    backup = path.with_name(path.name + ".bak")
    number = 1
    while backup.exists() or backup.is_symlink():
        backup = path.with_name(f"{path.name}.bak.{number}")
        number += 1
    return backup


def blocked_parent(target: Path) -> Path | None:
    """Find files and dangling symlinks that would prevent creating a directory."""
    for parent in target.parents:
        if parent.is_dir():
            return None
        if parent.exists() or parent.is_symlink():
            return parent
    return None


def reconcile(*, check: bool = False, backup: bool = False) -> bool:
    pending = []
    blocked = False
    invalid_parents = set()
    for source, target in destinations():
        if not source.exists():
            print(f"Missing source  {source}")
            blocked = True
            continue
        if target.is_symlink() and target.readlink() == source:
            continue
        if target.is_symlink() and target.exists() and target.samefile(source):
            continue
        if parent := blocked_parent(target):
            invalid_parents.add(parent)
            continue

        conflict = target.exists() or target.is_symlink()
        if conflict:
            print(f"Conflict  {target}")
            if not backup:
                blocked = True
        elif check:
            print(f"Missing link  {target}")
        pending.append((source, target, conflict))

    if invalid_parents:
        for parent in sorted(invalid_parents):
            print(f"Expected a directory  {parent}")
        return False
    if blocked or check:
        if not pending and not blocked:
            print("All links are correct.")
        return not pending and not blocked

    for source, target, conflict in pending:
        target.parent.mkdir(parents=True, exist_ok=True)
        if conflict:
            saved = backup_path(target)
            target.rename(saved)
            print(f"Saved  {target} -> {saved}")
        target.symlink_to(source)
        print(f"Linked  {target} -> {source}")
    return True
