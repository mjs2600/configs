"""Bootstrap a compatible mise without modifying system packages."""

import hashlib
import os
import platform
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

# SHA-256 digests of the standalone binaries at github.com/jdx/mise/releases.
VERSION = "2026.12.10"
CHECKSUMS = {
    "linux-x64": "9de5b9bcd0b7e06762581ec0294a6b3bca49da30833a63256287a6ef87572470",
    "linux-arm64": "c24055395affb92b0382529f5761fe3bb825094b03a5aaca37b91f47d2ba2de5",
    "macos-arm64": "381a5f05f3ad9c93f36a7c89fd9cbfdb30842b9522ac90c9133552afe3b2390b",
}


def install_binary(target: Path) -> None:
    machine = platform.machine()
    arch = {"x86_64": "x64", "aarch64": "arm64"}.get(machine, machine)
    system = "macos" if sys.platform == "darwin" else sys.platform
    asset = f"{system}-{arch}"
    if asset not in CHECKSUMS:
        raise RuntimeError(f"No mise binary configured for {asset}.")

    url = f"https://github.com/jdx/mise/releases/download/v{VERSION}/mise-v{VERSION}-{asset}"
    print(f"Installing mise {VERSION} at {target}. Restart your shell after setup.", flush=True)
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as directory:
        binary = Path(directory) / "mise"
        with binary.open("wb") as output:
            subprocess.run(["curl", "-fL", "--retry", "3", url], stdout=output, check=True)
        with binary.open("rb") as stream:
            if hashlib.file_digest(stream, "sha256").hexdigest() != CHECKSUMS[asset]:
                raise RuntimeError(f"Checksum mismatch for {url}. No binary installed.")
        binary.chmod(0o755)
        # Publish only a complete, verified binary and never replace an existing file.
        target.hardlink_to(binary)


def supports_lockfile(*, update: bool) -> bool:
    commands = {"install": ["--locked"]}
    if update:
        commands["lock"] = ["--global", "--bump", "--platform"]
    for command, flags in commands.items():
        help_text = subprocess.check_output(["mise", command, "--help"], text=True)
        if not all(flag in help_text for flag in flags):
            return False
    return True


def ensure_mise(*, update: bool) -> None:
    """Prefer a working installation. Linux distributions can lag behind mise.lock."""
    local = Path.home() / ".local/bin/mise"
    if sys.platform == "linux":
        os.environ["PATH"] = f"{local.parent}:{os.environ['PATH']}"
    else:
        os.environ["PATH"] += f":{local.parent}"
    if shutil.which("mise"):
        if supports_lockfile(update=update):
            return
        if sys.platform == "darwin":
            raise RuntimeError("Upgrade mise for locked installs with 'brew upgrade mise'.")

    if local.exists() or local.is_symlink():
        raise RuntimeError(f"Upgrade or move {local} to enable locked installs. File left intact.")
    install_binary(local)
