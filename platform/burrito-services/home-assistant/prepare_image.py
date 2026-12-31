import hashlib
import json
import lzma
import os
import re
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import BinaryIO
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, build_opener


class ReleaseRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        target = urlsplit(newurl)
        if target.scheme != "https" or target.netloc not in {"github.com", "release-assets.githubusercontent.com"}:
            raise ValueError(f"Unapproved release redirect: {target.scheme}://{target.hostname}")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def write_verified(source: BinaryIO, destination: Path, expected_bytes: int, expected_sha256: str) -> None:
    digest = hashlib.sha256()
    received = 0
    with destination.open("wb") as output:
        while chunk := source.read(1024**2):
            received += len(chunk)
            if received > expected_bytes:
                raise ValueError(f"{destination.name}: expected {expected_bytes} bytes, got at least {received}")
            digest.update(chunk)
            output.write(chunk)
    if received != expected_bytes:
        raise ValueError(f"{destination.name}: expected {expected_bytes} bytes, got {received}")
    if digest.hexdigest() != expected_sha256:
        raise ValueError(f"{destination.name}: SHA-256 does not match the pinned image")


def prepare(action: str, manifest: Path, destination: Path) -> None:
    # bpg/proxmox tolerates a missing source during refresh and reads its bytes only on upload.
    if action == "plan":
        return
    if action != "apply":
        raise ValueError(f"Unsupported Burrito action: {action!r}")

    image = json.loads(manifest.read_text())
    version = image["version"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+(?:\.[0-9]+)?", version):
        raise ValueError("The HAOS pin must name a numeric release")
    filename = f"haos_ova-{version}.qcow2"
    url = f"https://github.com/home-assistant/operating-system/releases/download/{version}/{filename}.xz"

    with TemporaryDirectory(dir=destination) as staging:
        disk = Path(staging) / filename
        archive = disk.with_suffix(".qcow2.xz")
        with build_opener(ReleaseRedirect()).open(url, timeout=60) as response:
            write_verified(response, archive, image["archive_bytes"], image["archive_sha256"])
        with lzma.open(archive, "rb") as response:
            write_verified(response, disk, image["qcow2_bytes"], image["qcow2_sha256"])
        # The provider uses the source mtime in its change detection.
        os.utime(disk, (0, 0))
        disk.replace(destination / filename)
    print(f"Prepared verified {filename}")


if __name__ == "__main__":
    try:
        prepare(os.environ.get("ACTION", ""), Path(sys.argv[1]), Path(sys.argv[2]))
    except (OSError, EOFError, ValueError, lzma.LZMAError) as error:
        sys.exit(f"HAOS image preparation failed: {error}")
