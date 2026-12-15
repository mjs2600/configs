"""Exercise shell commands and the project picker without touching user state."""

import os
import runpy
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
PICKER = runpy.run_path(str(ROOT / "scripts/tmux-project.py"))


class ProjectTest(unittest.TestCase):
    def test_distinct_tmux_names(self):
        names = [
            PICKER["session_name"](name)
            for name in ("Code/a/demo.foo", "Code/b/demo.foo", "Code/a/demo:foo", "Code/a/demo foo")
        ]
        self.assertEqual(len(set(names)), len(names))
        for name in names:
            self.assertRegex(name, r"^[a-zA-Z0-9_-]+$")

    @unittest.skipUnless(shutil.which("fd"), "fd unavailable")
    def test_projects_include_worktrees_and_rank_known_paths(self):
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory)
            first = home / "Code/a project"
            second = home / "Code/company/team/repo"
            (first / ".git").mkdir(parents=True)
            second.mkdir(parents=True)
            (second / ".git").write_text("gitdir: elsewhere")
            (home / "unrelated/.git").mkdir(parents=True)
            (home / "configs").mkdir()
            zoxide = home / "zoxide"
            zoxide.write_text('#!/bin/sh\necho "$HOME/Code/company/team/repo"\n')
            zoxide.chmod(0o755)
            with patch.dict(os.environ, HOME=str(home), PATH=f"{home}:{os.environ['PATH']}"):
                self.assertEqual(PICKER["projects"](home), [second, first, home / "configs"])


class EditorTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("harper-cli"), "Harper unavailable")
    def test_harper_checks_prose_and_comments(self):
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory)
            (home / "example.md").write_text("This is is an example.\n")
            (home / "example.py").write_text("# This is is an example.\n")
            result = subprocess.run(
                ["harper-cli", "lint", "--format", "compact", "example.md", "example.py"],
                cwd=home,
                env={"HOME": directory, "PATH": os.environ["PATH"]},
                text=True,
                capture_output=True,
            )
            self.assertEqual(result.returncode, 1, result.stderr)
            for name in ("example.md", "example.py"):
                self.assertRegex(result.stdout, rf"{name}.*RepeatedWords")

    @unittest.skipUnless(shutil.which("emacs"), "Emacs unavailable")
    def test_spacemacs_loads_shared_harper_config(self):
        with tempfile.TemporaryDirectory() as directory:
            env = {"HOME": directory, "PATH": os.environ["PATH"]}
            subprocess.run(
                [sys.executable, "-B", ROOT / "setup.py", "--links"],
                cwd=directory,
                env=env,
                stdout=subprocess.DEVNULL,
                check=True,
            )
            subprocess.run(
                [
                    "emacs",
                    "-Q",
                    "--batch",
                    "-l",
                    ROOT / ".spacemacs",
                    "--eval",
                    "(dotspacemacs/layers)",
                    "--eval",
                    "(dotspacemacs/user-init)",
                    "--eval",
                    "(unless (memq #'mjs/start-harper text-mode-hook) (kill-emacs 1))",
                ],
                cwd=directory,
                env=env,
                check=True,
                timeout=15,
            )


class ShellTest(unittest.TestCase):
    def test_syntax(self):
        for executable, flags, files in (
            ("fish", ["-Nn"], ["config.fish", "aliases.fish"]),
            ("zsh", ["-fn"], [".zshrc", "aliases.sh"]),
            ("luac", ["-p"], [ROOT / "init.lua", *(ROOT / "lua").rglob("*.lua")]),
        ):
            with self.subTest(tool=executable):
                if not shutil.which(executable):
                    self.skipTest(f"{executable} unavailable")
                for filename in files:
                    subprocess.run([executable, *flags, filename], check=True, cwd=ROOT)

    @unittest.skipUnless(shutil.which("fish"), "fish unavailable")
    def test_noninteractive_fish_preserves_standard_commands(self):
        with tempfile.TemporaryDirectory() as home:
            env = {"HOME": home, "PATH": "/usr/bin:/bin", "MISE_FISH_AUTO_ACTIVATE": "0"}
            (Path(home) / "demo.txt").write_text("hello")
            script = (
                'source "$argv[1]"; and find . -type f -name demo.txt; and grep -E hello demo.txt'
            )
            result = subprocess.run(
                [shutil.which("fish"), "-N", "-c", script, ROOT / "config.fish"],
                env=env,
                cwd=home,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout.splitlines(), ["./demo.txt", "hello"])
