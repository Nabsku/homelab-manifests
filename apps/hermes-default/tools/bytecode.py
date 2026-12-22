"""Seed bytecode from the pinned image only, never from a live profile."""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def warm(root: Path, revision: str) -> None:
    if not re.fullmatch(r"[a-f0-9]{64}", revision):
        raise ValueError("Invalid image digest")
    target = root / ("v1-" + revision)
    for old in root.iterdir():
        if old != target and old.name.startswith(("v1-", "pending-")):
            shutil.rmtree(old)
    if target.is_dir():
        print("Reusing gateway bytecode", revision)
        return

    with tempfile.TemporaryDirectory(dir=root, prefix="pending-") as tmp:
        work = Path(tmp)
        cache = work / "cache"
        subprocess.run(
            [sys.executable, "-I", "-X", f"pycache_prefix={cache}", "-c",
             "import gateway.run, hermes_cli.main, telegram.ext"],
            env={"HOME": tmp, "HERMES_HOME": tmp, "TMPDIR": tmp, "PATH": "/usr/bin:/bin",
                 "HERMES_DISABLE_LAZY_INSTALLS": "1"}, cwd=tmp, check=True, timeout=45,
        )
        # Publish only image paths. Plugin sources can be overmounted by stage2.
        image = cache / "opt/hermes"
        if (image / "plugins").exists():
            shutil.rmtree(image / "plugins")
        if not any((image / "gateway").glob("run.*.pyc")):
            raise RuntimeError("Gateway import did not produce bytecode")
        output = work / "output"
        (output / "opt").mkdir(parents=True)
        image.rename(output / "opt/hermes")
        output.rename(target)
        print("Prepared gateway bytecode", revision)


if __name__ == "__main__":
    warm(Path(sys.argv[1]), os.environ["IMAGE_DIGEST"])
