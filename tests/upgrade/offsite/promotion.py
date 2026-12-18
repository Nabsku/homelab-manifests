"""Select image-only offsite promotions from a fetched GitHub merge commit."""

import os
import re
import subprocess
import sys

PAPERLESS = re.compile(
    rb"^ +image: (ghcr\.io/paperless-ngx/paperless-ngx:[\w.-]+@sha256:[0-9a-f]{64})\n +name: paperless$",
    re.MULTILINE,
)
CERT_MANAGER = re.compile(
    rb"^ +(?:image: |- --acme-http01-solver-image=)"
    rb"(quay\.io/jetstack/cert-manager-(controller|webhook|cainjector|startupapicheck|acmesolver)"
    rb":v\d+\.\d+\.\d+@sha256:[0-9a-f]{64})$",
    re.MULTILINE,
)


def git(*args):
    return subprocess.check_output(["git", *args])


def select():
    base, candidate, merge = os.environ["BASE"], os.environ["CANDIDATE"], os.environ["GITHUB_SHA"]
    app = {
        "environments/prod-next/apps/paperless": "apps/paperless",
        "environments/prod-next/platform/cert-manager": "platform/cert-manager",
    }.get(os.environ["GITHUB_HEAD_REF"])
    if not app:
        return
    manifest = f"{app}/manifest.yaml"
    if git("rev-parse", f"{merge}^1", f"{merge}^2").decode().splitlines() != [base, candidate]:
        raise SystemExit("Merge parents do not match the promotion event")

    # Unrelated production updates may be missing from the proposal branch.
    paths = git("diff", "--no-renames", "--name-only", "-z", base, merge).decode().split("\0")
    if manifest not in paths or set(paths) - {"", manifest, f"{app}/README.md", f"{app}/hydrator.metadata"}:
        return
    git("diff", "--exit-code", "--name-only", candidate, merge, "--", app)

    before, after = [git("cat-file", "blob", f"{sha}:{manifest}") for sha in (base, candidate)]
    if app == "platform/cert-manager":
        # Preserve every byte except the pinned images, including the solver argument.
        old, new = [CERT_MANAGER.findall(data) for data in (before, after)]
        if len(old) != 5 or len(new) != 5 or len({role for _, role in old}) != 5:
            return
        for (src, role), (dst, target) in zip(old, new):
            if role != target or (role == b"controller" and src == dst):
                return
            before = before.replace(src, dst, 1)
        if before == after:
            return app, {}
        return

    old, new = PAPERLESS.findall(before), PAPERLESS.findall(after)
    if len(old) != 1 or len(new) != 1 or old == new or before.replace(old[0], new[0], 1) != after:
        return
    return app, {"BASE_IMAGE": old[0].decode(), "CANDIDATE_IMAGE": new[0].decode()}


if __name__ == "__main__":
    selection = select()
    if selection:
        app, _ = selection
        print("eligible=true")
        print(f"app={app.split('/')[-1]}")
    else:
        print("Not an enrolled image-only promotion; skipping offsite replay.", file=sys.stderr)
