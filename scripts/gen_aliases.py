#!/usr/bin/env python3
"""Generate aliases.fish and aliases.sh from aliases.toml."""

from __future__ import annotations

import argparse
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "aliases.toml"
HEADER = (
    "# AUTO-GENERATED from aliases.toml by scripts/gen_aliases.py.\n"
    "# Edit aliases.toml and run `just gen-aliases`.\n\n"
)


def _sh_quote(value: str) -> str:
    """POSIX-safe single-quote: 'foo'\''bar' -> 'foo'\\''bar'."""
    return "'" + value.replace("'", "'\\''") + "'"


def render_fish(entries: list[dict]) -> str:
    out = [HEADER]
    for e in entries:
        line = _fish_line(e)
        if e.get("needs"):
            out.append(f"command -q {e['needs']}; and {line}\n")
        else:
            out.append(f"{line}\n")
    return "".join(out)


def _fish_line(e: dict) -> str:
    cmd = "abbr -a" if e.get("abbr") else "alias"
    return f"{cmd} {e['name']} {_sh_quote(e['value'])}"


def render_sh(entries: list[dict]) -> str:
    out = [HEADER]
    for e in entries:
        line = f"alias {e['name']}={_sh_quote(e['value'])}"
        if e.get("needs"):
            out.append(f"command -v {e['needs']} >/dev/null && {line}\n")
        else:
            out.append(f"{line}\n")
    return "".join(out)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Report outdated generated files.")
    args = parser.parse_args()
    with open(SRC, "rb") as f:
        data = tomllib.load(f)
    entries = data.get("alias", [])

    stale = False
    for name, render in (("aliases.fish", render_fish), ("aliases.sh", render_sh)):
        path = ROOT / name
        content = render(entries)
        if path.is_file() and path.read_text() == content:
            continue
        if args.check:
            print(f"Run just gen-aliases to refresh {name}", file=sys.stderr)
            stale = True
        else:
            path.write_text(content)
            print(f"Updated {name}")
    return int(stale)


if __name__ == "__main__":
    sys.exit(main())
