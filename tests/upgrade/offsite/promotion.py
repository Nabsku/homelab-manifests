"""Select image-only offsite promotions from a fetched GitHub merge commit."""

import json
import os
import re
import subprocess
import sys

IMAGE = re.compile(rb"([^@\s]+):[\w.-]+@sha256:[0-9a-f]{64}")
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
    if git("rev-parse", f"{merge}^1", f"{merge}^2").decode().splitlines() != [base, candidate]:
        raise SystemExit("Merge parents do not match the promotion event")

    apps = json.loads(subprocess.check_output(["bash", "tests/upgrade/select.sh", base, merge, "rendered"]))
    if len(apps) != 1 or apps[0]["replay"] != "offsite":
        return
    app = apps[0]["path"]
    if os.environ["GITHUB_HEAD_REF"] != f"environments/prod-next/{app}":
        return
    manifest = f"{app}/manifest.yaml"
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

    # Only the application's own container may change, never a sidecar or its repository.
    query = 'select(.kind == "Deployment") | .spec.template.spec.containers[] | select(.name == strenv(APP)) | .image'
    old, new = [subprocess.check_output(["yq", "-N", query, "-"], input=data,
                                        env={**os.environ, "APP": apps[0]["name"]}).strip() for data in (before, after)]
    src, dst = IMAGE.fullmatch(old), IMAGE.fullmatch(new)
    if not src or not dst or src[1] != dst[1] or old == new or before.replace(old, new, 1) != after:
        return
    return app, {"BASE_IMAGE": old.decode(), "CANDIDATE_IMAGE": new.decode()}


if __name__ == "__main__":
    selection = select()
    if selection:
        app, _ = selection
        print("eligible=true")
        name = app.split("/")[-1]
        print(f"app={name}")
        print(f"opt_in={name.upper().replace('-', '_')}_OFFSITE")
    else:
        print("Not an enrolled image-only promotion; skipping offsite replay.", file=sys.stderr)
