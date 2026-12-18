"""Checked commands shared by the local and offsite runners."""

import subprocess
from pathlib import Path


def run(
    *args: str | Path, data: bytes | None = None, cwd: Path | None = None, env: dict[str, str] | None = None
) -> None:
    subprocess.run(args, input=data, cwd=cwd, env=env, check=True)


def read(
    *args: str | Path, data: bytes | None = None, cwd: Path | None = None, env: dict[str, str] | None = None
) -> bytes:
    return subprocess.check_output(args, input=data, cwd=cwd, env=env)
