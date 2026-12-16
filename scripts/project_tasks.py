"""Default just recipes for Python and Rust projects under ~/Code."""

import shlex
import subprocess
import sys
import tomllib
from pathlib import Path

MARKERS = {
    "python": ("pyproject.toml", "uv.lock", "pytest.ini", "setup.py", "setup.cfg"),
    "rust": ("Cargo.toml",),
}

# Reuse the Fish and Zsh commands. Only simple argument lists belong here.
TASKS = {
    "python": {
        "test": ["pt"],
        "lint": ["plint"],
        "fmt": ["pfmt"],
        "check": ["plint", "pcheck"],
        "coverage": ["pcov"],
        "run": ["ur"],
    },
    "rust": {
        "test": ["cnt"],
        "lint": ["clint"],
        "fmt": ["cfmt"],
        "check": ["ccheck"],
        "coverage": ["ccov"],
        "run": ["cr"],
    },
}


def project(start: Path, language: str | None) -> tuple[Path, str]:
    """Use the nearest matching manifest without crossing a repository boundary."""
    code = (Path.home() / "Code").resolve()
    for directory in (start, *start.parents):
        if directory == code or code not in directory.parents:
            break
        found = [
            name
            for name, markers in MARKERS.items()
            if language in (None, name) and any((directory / f).is_file() for f in markers)
        ]
        if len(found) > 1:
            raise SystemExit("Mixed project. Pass --python or --rust after the recipe name.")
        if found:
            return directory, found[0]
        if (directory / ".git").exists():
            break
    raise SystemExit(f"No {language or 'Python or Rust'} project found here.")


def main(task: str, args: list[str]) -> int:
    language = None
    if args and args[0] in ("--python", "--rust"):
        language = args.pop(0)[2:]
    root, language = project(Path.cwd(), language)
    config = Path(__file__).resolve().parents[1] / "aliases.toml"
    aliases = {
        entry["name"]: entry["value"] for entry in tomllib.loads(config.read_text())["alias"]
    }
    for step in TASKS[language][task]:
        command = shlex.split(aliases[step])
        result = subprocess.run([*command, *args], cwd=root, check=False)
        if result.returncode:
            return result.returncode
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2:]))
