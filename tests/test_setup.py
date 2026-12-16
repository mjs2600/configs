"""Regression tests for the installer. No real package manager is invoked."""

import os
import shutil
import subprocess
import sys
import tempfile
import tomllib
import unittest
from pathlib import Path
from unittest.mock import call, patch

import setup
from scripts import plugins

ROOT = Path(__file__).resolve().parents[1]


class LinksTest(unittest.TestCase):
    def setUp(self):
        home = tempfile.TemporaryDirectory()
        self.addCleanup(home.cleanup)
        self.home = Path(home.name)
        self.env = {"HOME": home.name, "PATH": os.environ["PATH"]}

    def invoke(self, *args, success=True):
        result = subprocess.run(
            [sys.executable, "-B", ROOT / "setup.py", *args],
            check=False,
            cwd=self.home,
            env=self.env,
            text=True,
            capture_output=True,
        )
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
        return result.stdout + result.stderr

    def test_doctor_leaves_home_untouched(self):
        target = self.home / ".zshrc"
        target.write_text("local settings")
        output = self.invoke("--check", success=False)
        self.assertIn("Conflict", output)
        self.assertIn("Missing link", output)
        self.assertEqual(list(self.home.iterdir()), [target])
        self.assertEqual(target.read_text(), "local settings")

    def test_preserves_files_directories_and_dangling_links(self):
        directory = self.home / ".config/nvim/lua"
        directory.mkdir(parents=True)
        (directory / "local.lua").write_text("local")
        (self.home / ".zshrc").write_text("mine")
        (self.home / ".zshrc.bak").write_text("older")
        (self.home / "aliases.sh").symlink_to("missing")
        self.invoke("--links", success=False)
        self.assertFalse((self.home / ".tmux.conf").exists(), "No partial install")
        self.assertEqual((directory / "local.lua").read_text(), "local")
        self.assertEqual((self.home / ".zshrc").read_text(), "mine")
        self.assertEqual((self.home / "aliases.sh").readlink(), Path("missing"))

        self.invoke("--links", "--backup")
        self.assertEqual((directory.parent / "lua.bak/local.lua").read_text(), "local")
        self.assertEqual((self.home / ".zshrc.bak").read_text(), "older")
        self.assertEqual((self.home / ".zshrc.bak.1").read_text(), "mine")
        self.assertEqual((self.home / "aliases.sh.bak").readlink(), Path("missing"))

    def test_two_runs_leave_the_same_links(self):
        self.invoke("--links")
        with patch.dict(os.environ, HOME=str(self.home)):
            links = list(setup.links.destinations())
        for source, target in links:
            self.assertTrue(target.is_symlink())
            self.assertTrue(target.samefile(source))
        self.assertNotIn("Linked", self.invoke("--links"))
        self.assertTrue((self.home / ".config/mise/config.toml").samefile(ROOT / "mise.toml"))

    def test_blocked_parent_stops_before_creating_any_links(self):
        parent = self.home / ".config"
        parent.write_text("local")
        output = self.invoke("--links", "--backup", success=False)
        self.assertIn("Expected a directory", output)
        self.assertEqual(list(self.home.iterdir()), [parent])
        self.assertEqual(parent.read_text(), "local")

    @unittest.skipUnless(shutil.which("mise"), "mise unavailable")
    def test_project_rust_toolchain_overrides_global_stable(self):
        self.invoke("--links")
        self.env.update(MISE_OFFLINE="1", MISE_AUTO_INSTALL="0", RUSTUP_TOOLCHAIN="stable")
        project = self.home / "Code" / "demo"
        source = project / "src"
        source.mkdir(parents=True)
        (project / "rust-toolchain.toml").write_text('[toolchain]\nchannel = "1.87.0"\n')
        for folder, expected in ((source, "1.87.0"), (project.parent, "stable")):
            version = subprocess.check_output(
                ["mise", "current", "rust"], cwd=folder, env=self.env, text=True
            )
            self.assertEqual(version.strip(), expected)

    def stub_installers(self, mise_status=0):
        # Keep the tests offline even in a checkout without an initialized TPM.
        for name, code in (("git", 0), ("mise", mise_status)):
            binary = self.home / name
            binary.write_text(
                "#!/bin/sh\n"
                'if [ "$2" = "--help" ]; then echo "flags --locked --global --bump --platform"; exit 0; fi\n'
                f'echo "{name} $*" >> "$HOME/calls"\nexit {code}\n'
            )
            binary.chmod(0o755)
        self.env["PATH"] = f"{self.home}:{self.env['PATH']}"

    def mise_calls(self):
        calls = (self.home / "calls").read_text().splitlines()
        return [line for line in calls if line.startswith("mise ")]

    def test_sync_stops_when_mise_fails(self):
        self.stub_installers(mise_status=42)
        self.invoke("--sync", success=False)
        self.assertEqual(self.mise_calls(), ["mise install --locked"])

    def test_old_mise_gets_upgrade_instructions_before_install(self):
        self.stub_installers()
        (self.home / "mise").write_text("#!/bin/sh\necho 'install --dry-run'\n")
        output = self.invoke("--sync", success=False)
        self.assertIn("mise install --locked", output)
        self.assertIn("apt install --only-upgrade mise", output)

    def test_sync_restores_tools_and_runs_plugins_inside_mise(self):
        self.stub_installers()
        self.invoke("--sync")
        self.assertEqual(
            self.mise_calls(),
            [
                "mise install --locked",
                "mise exec -- python3 scripts/plugins.py",
            ],
        )

    def test_update_refreshes_only_the_requested_tools(self):
        self.stub_installers()
        lock = f"mise lock --global --bump --platform {setup.LOCK_PLATFORMS}"
        update = [lock, "mise install --locked", "mise upgrade --global rust"]
        self.invoke("--update", "mise")
        self.assertEqual(self.mise_calls(), update)
        (self.home / "calls").write_text("")
        self.invoke("--update")
        self.assertEqual(
            self.mise_calls(),
            [*update, "mise exec -- python3 scripts/plugins.py --update"],
        )


class InstallTest(unittest.TestCase):
    def test_packages_match_distribution(self):
        for manager, package in (
            ("apt-get", "build-essential"),
            ("dnf", "gcc-c++"),
            ("pacman", "base-devel"),
        ):
            with (
                self.subTest(manager=manager),
                patch.object(sys, "platform", "linux"),
                patch("setup.shutil.which", side_effect=lambda exe, target=manager: exe == target),
                patch("setup.run") as run,
            ):
                setup.install_packages()
                command = run.call_args.args
                self.assertIn(manager, command)
                self.assertIn(package, command)
                self.assertIn("fish", command)
                self.assertIn("gdb", command)
                if manager != "apt-get":
                    self.assertNotIn("build-essential", command)

    @patch("setup.run")
    @patch("setup.shutil.which", return_value="/opt/homebrew/bin/brew")
    @patch.object(sys, "platform", "darwin")
    def test_bootstrap_does_not_upgrade_brew(self, which, run):
        setup.install_packages()
        self.assertIn("--no-upgrade", run.call_args.args)

    @patch.object(sys, "platform", "darwin")
    @patch("setup.shutil.which", return_value="/opt/homebrew/bin/brew")
    @patch("setup.subprocess.check_output")
    @patch("setup.run")
    def test_brew_update_stays_within_core_and_declared_casks(self, run, listing, which):
        listing.side_effect = [
            "fish\nd12frosted/emacs-plus/emacs-plus@30\nhomebrew/core/aspell\n",
            "kitty\n",
        ]
        setup.update_brew()
        self.assertEqual(
            run.call_args_list,
            [
                call("brew", "bundle", "--file=Brewfile", "--no-upgrade"),
                call("brew", "upgrade", "--formula", "fish", "homebrew/core/aspell"),
                call("brew", "upgrade", "--cask", "kitty"),
            ],
        )

    @patch.object(sys, "platform", "linux")
    @patch("setup.run")
    def test_brew_update_skips_linux(self, run):
        setup.update_brew()
        run.assert_not_called()

    @patch("scripts.plugins.run")
    def test_nvim_restores_by_default(self, run):
        plugins.nvim(update=False)
        self.assertIn("+Lazy! restore", run.call_args.args)
        plugins.nvim(update=True)
        self.assertIn("+Lazy! update", run.call_args.args)

    def test_lock_covers_configured_tools_and_platforms(self):
        tools = tomllib.loads((ROOT / "mise.toml").read_text())["tools"]
        locked = tomllib.loads((ROOT / "mise.lock").read_text())["tools"]
        self.assertEqual(tools["rust"]["components"], locked["rust"][0]["options"]["components"])
        self.assertEqual(set(tools), set(locked))
        for name, entries in locked.items():
            with self.subTest(tool=name):
                spec = tools[name]
                version = spec["version"] if isinstance(spec, dict) else spec
                self.assertIn(version, entries[0]["specifiers"])
                if name != "rust":  # rustup manages its own downloads.
                    for platform in setup.LOCK_PLATFORMS.split(","):
                        self.assertIn("platforms." + platform, entries[0])
