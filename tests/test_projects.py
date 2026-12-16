"""Run the shared recipes in disposable repositories with recording tools."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(shutil.which("just"), "just unavailable")
class ProjectTasksTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        home = Path(temp.name).resolve()
        self.project = home / "Code/project with spaces"
        self.cwd = self.project / "sub"
        self.cwd.mkdir(parents=True)
        (self.project / ".git").mkdir()
        (home / "configs").symlink_to(ROOT)
        (home / "Code/justfile").symlink_to(ROOT / "projects.just")
        self.log = home / "calls"
        self.env = dict(os.environ, HOME=str(home), PATH=f"{home}:{os.environ['PATH']}")
        for tool in ("uv", "ruff", "ty", "cargo"):
            path = home / tool
            path.write_text(
                f"#!{sys.executable}\n"
                "import json, os, sys\n"
                "from pathlib import Path\n"
                "with (Path.home() / 'calls').open('a') as log:\n"
                "    print(json.dumps([os.getcwd(), Path(sys.argv[0]).name, *sys.argv[1:]]), file=log)\n"
                "sys.exit(int(os.getenv('TOOL_STATUS', '0')))\n"
            )
            path.chmod(0o755)

    def recipe(self, *args: str, success: bool = True):
        self.log.write_text("")
        result = subprocess.run(
            ["just", *args], cwd=self.cwd, env=self.env, text=True, capture_output=True, check=False
        )
        self.assertEqual(result.returncode == 0, success, result.stderr)
        return [json.loads(line) for line in self.log.read_text().splitlines()]

    def test_python_and_rust_recipes(self):
        commands = {
            "pyproject.toml": {
                "test": ["uv run --with pytest python -m pytest"],
                "lint": ["ruff check"],
                "fmt": ["ruff format"],
                "check": ["ruff check", "ty check"],
                "coverage": [
                    "uv run --with pytest-cov python -m pytest --cov --cov-report=term-missing"
                ],
                "run": ["uv run"],
            },
            "Cargo.toml": {
                "test": ["cargo nextest run"],
                "lint": ["cargo clippy --all-targets"],
                "fmt": ["cargo fmt --all"],
                "check": ["cargo check --all-targets"],
                "coverage": ["cargo llvm-cov nextest --workspace"],
                "run": ["cargo run"],
            },
        }
        for marker, tasks in commands.items():
            (self.project / marker).touch()
            for task, steps in tasks.items():
                with self.subTest(task=task, marker=marker):
                    expected = [[str(self.project), *step.split()] for step in steps]
                    self.assertEqual(self.recipe(task), expected)
            (self.project / marker).unlink()

    def test_boundaries_arguments_and_precedence(self):
        (self.project.parent / "pyproject.toml").touch()
        self.assertEqual(self.recipe("fmt", success=False), [])
        for marker in ("Cargo.toml", "pyproject.toml"):
            (self.project / marker).touch()
        self.assertEqual(self.recipe("fmt", success=False), [])
        calls = self.recipe("test", "--python", "-k", "one or two")
        self.assertEqual(calls[0][-2:], ["-k", "one or two"])
        self.assertEqual(self.recipe("test", "--rust")[0][1:], ["cargo", "nextest", "run"])
        (self.cwd / ".git").write_text("gitdir: elsewhere")
        self.assertEqual(self.recipe("fmt", "--rust", success=False), [])
        (self.project / "Justfile").write_text("test:\n    @echo local\n")
        self.assertEqual(self.recipe("test"), [])

    def test_stop_on_failed_step(self):
        (self.project / "pyproject.toml").touch()
        self.env["TOOL_STATUS"] = "3"
        self.assertEqual(
            self.recipe("check", success=False), [[str(self.project), "ruff", "check"]]
        )
