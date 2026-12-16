"""Exercise shell commands and the project picker without touching user state."""

import os
import runpy
import shutil
import subprocess
import sys
import tempfile
import tomllib
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
PICKER = runpy.run_path(str(ROOT / "scripts/tmux-project.py"))


def editor_env(home: str, tool: str) -> dict[str, str]:
    # A new mise tool may only have a shim on PATH until the shell is refreshed.
    # Resolve it before changing HOME so the shim can see the real installation.
    path = os.environ["PATH"]
    executable = shutil.which(tool)
    if executable and Path(executable).parent.parts[-2:] == ("mise", "shims"):
        binary = subprocess.check_output(
            ["mise", "which", tool], text=True, env={**os.environ, "MISE_OFFLINE": "1"}
        )
        path = f"{Path(binary.strip()).parent}:{path}"
    return {"HOME": home, "PATH": path, "NVIM_LOG_FILE": os.devnull}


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
                command = [sys.executable, ROOT / "scripts/tmux-project.py"]
                paths = subprocess.check_output([*command, "--list"], text=True)
                self.assertEqual(
                    paths.splitlines(), list(map(str, [second, first, home / "configs"]))
                )
                picker = home / "fzf"
                picker.write_text("#!/bin/sh\nsed -n '2p'\n")
                picker.chmod(0o755)
                choice = subprocess.check_output([*command, "--pick"], text=True)
                self.assertEqual(choice.strip(), str(first))


class EditorTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("harper-cli"), "Harper unavailable")
    def test_harper_checks_prose_and_comments(self):
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory)
            (home / "example.md").write_text("This is is an example.\n")
            (home / "example.py").write_text("# This is is an example.\n")
            result = subprocess.run(
                ["harper-cli", "lint", "--format", "compact", "example.md", "example.py"],
                check=False,
                cwd=home,
                env=editor_env(directory, "harper-cli"),
                text=True,
                capture_output=True,
            )
            self.assertEqual(result.returncode, 1, result.stderr)
            for name in ("example.md", "example.py"):
                self.assertRegex(result.stdout, rf"{name}.*RepeatedWords")

    @unittest.skipUnless(shutil.which("emacs"), "Emacs unavailable")
    def test_spacemacs_loads_shared_editor_config(self):
        with tempfile.TemporaryDirectory() as directory:
            env = editor_env(directory, "ruff")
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
                    "-l",
                    ROOT / "tests/emacs.el",
                ],
                cwd=directory,
                env=env,
                check=True,
                timeout=15,
            )

    def run_neovim(self, script: str) -> None:
        if not shutil.which("nvim"):
            self.skipTest("Neovim unavailable")
        with tempfile.TemporaryDirectory() as directory:
            subprocess.run(
                [
                    "nvim",
                    "--headless",
                    "-u",
                    "NONE",
                    "-i",
                    "NONE",
                    "-n",
                    "-l",
                    ROOT / "tests" / script,
                    ROOT,
                ],
                cwd=directory,
                env=editor_env(directory, "nvim"),
                check=True,
                timeout=15,
            )

    def test_neovim_tools_and_copilot(self):
        self.run_neovim("nvim.lua")

    def test_neovim_markdown_and_obsidian(self):
        self.run_neovim("markdown.lua")

    def test_neovim_shortcuts(self):
        self.run_neovim("shortcuts.lua")

    def test_neovim_mixed_language_tests(self):
        self.run_neovim("neotest.lua")


class RustTest(unittest.TestCase):
    def test_offline_crate(self):
        for tool in (
            "cargo",
            "rustc",
            "rustfmt",
            "cargo-clippy",
            "cargo-nextest",
            "cargo-llvm-cov",
            "rust-analyzer",
        ):
            if not shutil.which(tool):
                self.skipTest(f"{tool} unavailable")

        with tempfile.TemporaryDirectory() as directory:
            crate = Path(directory)
            (crate / "src").mkdir()
            (crate / "Cargo.toml").write_text(
                '[package]\nname = "smoke_test"\nversion = "0.1.0"\nedition = "2021"\n'
            )
            (crate / "src/lib.rs").write_text(
                "pub fn add(a: i32, b: i32) -> i32 {\n    a + b\n}\n\n"
                "#[test]\nfn adds() {\n    assert_eq!(add(2, 3), 5);\n}\n"
            )
            # A Rust proxy can exist even when the server is missing.
            for command in (
                ["rust-analyzer", "--version"],
                ["cargo", "fmt", "--all", "--check"],
                ["cargo", "clippy", "--all-targets", "--", "-D", "warnings"],
                ["cargo", "test"],
                ["cargo", "nextest", "run"],
                ["cargo", "llvm-cov", "nextest", "--workspace"],
            ):
                with self.subTest(command=command):
                    result = subprocess.run(
                        command,
                        cwd=crate,
                        env={
                            **os.environ,
                            "CARGO_NET_OFFLINE": "true",
                            "MISE_OFFLINE": "1",
                            "MISE_AUTO_INSTALL": "0",
                            "RUSTUP_AUTO_INSTALL": "0",
                        },
                        capture_output=True,
                        text=True,
                        check=False,
                        timeout=60,
                    )
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    if "llvm-cov" in command:
                        self.assertIn("TOTAL", result.stdout)


class ShellTest(unittest.TestCase):
    def test_documented_aliases(self):
        names = [
            entry["name"] for entry in tomllib.loads((ROOT / "aliases.toml").read_text())["alias"]
        ]
        self.assertEqual(len(names), len(set(names)), "Duplicate alias in aliases.toml")
        table = (ROOT / "SHORTCUTS.md").read_text().split("| Fish and Zsh |", 1)[1]
        for line in table.splitlines():
            if line.startswith("| `"):
                keys = line.split("|")[1].split("`")[1::2]
                for key in keys:
                    self.assertIn(key.split()[0], [*names, "Ctrl-r", "cdproj"])

    def test_syntax(self):
        for executable, flags, files in (
            ("fish", ["-Nn"], ["mise-activate.fish", "config.fish", "aliases.fish"]),
            ("zsh", ["-fn"], [".zshrc", "aliases.sh"]),
            ("luac", ["-p"], [ROOT / "init.lua", *(ROOT / "lua").rglob("*.lua")]),
        ):
            with self.subTest(tool=executable):
                if not shutil.which(executable):
                    self.skipTest(f"{executable} unavailable")
                for filename in files:
                    subprocess.run([executable, *flags, filename], check=True, cwd=ROOT)

    def test_noninteractive_fish_preserves_standard_commands(self):
        fish = shutil.which("fish")
        if not fish:
            self.skipTest("fish unavailable")
        with tempfile.TemporaryDirectory() as home:
            env = {"HOME": home, "PATH": "/usr/bin:/bin", "MISE_FISH_AUTO_ACTIVATE": "0"}
            (Path(home) / "demo.txt").write_text("hello")
            script = (
                'source "$argv[1]"; and find . -type f -name demo.txt; and grep -E hello demo.txt'
            )
            result = subprocess.run(
                [fish, "-N", "-c", script, ROOT / "config.fish"],
                check=False,
                env=env,
                cwd=home,
                capture_output=True,
                text=True,
                timeout=10,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout.splitlines(), ["./demo.txt", "hello"])
