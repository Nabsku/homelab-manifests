"""Select image-only Paperless promotions from a fetched GitHub merge commit."""

import os
import re
import subprocess
import sys

APP = "apps/paperless"
MANIFEST = f"{APP}/manifest.yaml"
IMAGE = re.compile(
    rb"^ +image: (ghcr\.io/paperless-ngx/paperless-ngx:[\w.-]+@sha256:[0-9a-f]{64})\n +name: paperless$",
    re.MULTILINE,
)


def git(*args):
    return subprocess.check_output(["git", *args])


def select(base, candidate, merge):
    if git("rev-parse", f"{merge}^1", f"{merge}^2").decode().splitlines() != [base, candidate]:
        raise SystemExit("Merge parents do not match the promotion event")

    # Unrelated production updates may be missing from the proposal branch.
    paths = git("diff", "--no-renames", "--name-only", "-z", base, merge).decode().split("\0")
    if MANIFEST not in paths or set(paths) - {"", MANIFEST, f"{APP}/README.md", f"{APP}/hydrator.metadata"}:
        return
    git("diff", "--exit-code", "--name-only", candidate, merge, "--", APP)

    before, after = [git("cat-file", "blob", f"{sha}:{MANIFEST}") for sha in (base, candidate)]
    old, new = IMAGE.findall(before), IMAGE.findall(after)
    if len(old) != 1 or len(new) != 1 or old == new or before.replace(old[0], new[0], 1) != after:
        return
    return old[0].decode(), new[0].decode()


if __name__ == "__main__":
    images = select(os.environ["BASE"], os.environ["CANDIDATE"], os.environ["GITHUB_SHA"])
    if images:
        print("eligible=true")
    else:
        print("Not a Paperless image-only promotion; skipping offsite replay.", file=sys.stderr)
