"""Avoid two expensive ownership walks on the rootless Kata gateway."""

import hashlib
import subprocess
import sys
from pathlib import Path

HOOK = Path("/opt/hermes/docker/stage2-hook.sh")
REVIEWED = "4d4975d00804bf53036ce6863e6b9c703bbeb600fb889161bafd132c274d62c2"
LOOP = b"for sub in profiles cron installs cache/uv platforms/pairing pairing; do"


def prepare(source: bytes, destination: Path) -> bool:
    matched = hashlib.sha256(source).hexdigest() == REVIEWED and source.count(LOOP) == 1
    if matched:
        source = source.replace(LOOP, LOOP.replace(b" installs cache/uv", b""))
    else:
        print("Unrecognized Hermes stage2 hook; keeping upstream ownership checks", file=sys.stderr)
    destination.write_bytes(source)
    destination.chmod(0o755)
    return matched


if __name__ == "__main__":
    output = Path(sys.argv[1]) / HOOK.name
    original = HOOK.read_bytes()
    applied = prepare(original, output)
    if sys.argv[2:] == ["--check"]:
        if not applied:
            sys.exit("Review the updated hook or remove the workaround")
        launcher = Path("/etc/cont-init.d/01-hermes-setup").read_text()
        assert f"exec {HOOK}" in launcher.splitlines()
        assert output.read_bytes() == original.replace(b"cron installs cache/uv platforms", b"cron platforms", 1)
        subprocess.run(["/bin/sh", "-n", str(output)], check=True)
        changed = original + b"\n# upstream change\n"
        assert not prepare(changed, output)
        assert output.read_bytes() == changed
