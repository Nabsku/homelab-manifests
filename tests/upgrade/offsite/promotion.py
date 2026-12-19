"""Check rendered promotions against the event and trusted enrollment."""

import argparse
import json
import os
import re
import subprocess
import sys
from typing import NamedTuple

from selection import CNPG, Replay, Revisions, applications, commit, git

IMAGE = re.compile(rb"([^@\s]+):[\w.-]+@sha256:[0-9a-f]{64}")
CERT_MANAGER = re.compile(
    rb"^ +(?:image: |- --acme-http01-solver-image=)"
    rb"(quay\.io/jetstack/cert-manager-(controller|webhook|cainjector|startupapicheck|acmesolver)"
    rb":v\d+\.\d+\.\d+@sha256:[0-9a-f]{64})$",
    re.MULTILINE,
)


class Promotion(NamedTuple):
    app: str
    images: dict[str, str]


def current() -> None:
    repo, number = os.environ["GITHUB_REPOSITORY"], os.environ["PROMOTION"]
    base, head = os.environ["BASE"], os.environ["CANDIDATE"]
    pr = json.loads(subprocess.check_output(["gh", "api", f"repos/{repo}/pulls/{number}"]))
    if not (
        pr["state"] == "open"
        and pr["draft"] is False
        and pr["base"]["ref"] == "environments/prod"
        and pr["base"]["sha"] == base
        and pr["head"]["repo"]["full_name"] == repo
        and pr["head"]["ref"] == os.environ["GITHUB_HEAD_REF"]
        and pr["head"]["sha"] == head
    ):
        raise SystemExit(f"Cannot confirm current promotion #{number} at {base} → {head}")


def verify(path: str) -> None:
    git("diff", "--exit-code", "--name-only", os.environ["CANDIDATE"], os.environ["GITHUB_SHA"], "--", path + "/")


def revisions() -> Revisions:
    base, candidate, merge = os.environ["BASE"], os.environ["CANDIDATE"], os.environ["GITHUB_SHA"]
    revs = Revisions(base, merge)
    if git("rev-list", "--parents", "-1", revs.head).decode().split() != [merge, base, candidate]:
        raise SystemExit("Merge parents do not match the promotion event")

    return revs


def select() -> Promotion | None:
    revs = revisions()
    apps = applications(revs, rendered=True)
    if len(apps) != 1 or apps[0]["replay"] != Replay.OFFSITE:
        return
    app = apps[0]["path"]
    if os.environ["GITHUB_HEAD_REF"] != f"environments/prod-next/{app}":
        return
    manifest = f"{app}/manifest.yaml"
    # Unrelated production updates may be missing from the proposal branch.
    if revs.changed - {manifest, f"{app}/README.md", f"{app}/hydrator.metadata"}:
        return
    verify(app)

    before, after = [git("cat-file", "blob", f"{sha}:{manifest}") for sha in (revs.base, os.environ["CANDIDATE"])]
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
            return Promotion(app, {})
        return

    # Only the application's own container may change, never a sidecar or its repository.
    query = 'select(.kind == "Deployment") | .spec.template.spec.containers[] | select(.name == strenv(APP)) | .image'
    env = {**os.environ, "APP": apps[0]["name"]}
    old, new = [
        subprocess.check_output(["yq", "-N", query, "-"], input=data, env=env).strip() for data in (before, after)
    ]
    src, dst = IMAGE.fullmatch(old), IMAGE.fullmatch(new)
    if not src or not dst or src[1] != dst[1] or old == new or before.replace(old, new, 1) != after:
        return
    return Promotion(app, {"BASE_IMAGE": old.decode(), "CANDIDATE_IMAGE": new.decode()})


def offsite() -> None:
    selection = select()
    if selection:
        name = selection.app.split("/")[-1]
        print(f"app={name}")
        print(f"opt_in={name.upper().replace('-', '_')}_OFFSITE")
    else:
        print("Not an enrolled image-only promotion; skipping offsite replay.", file=sys.stderr)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--current", action="store_true")
    mode.add_argument("--verify", metavar="PATH")
    mode.add_argument("--rendered", action="store_true")
    args = parser.parse_args()
    if args.current:
        current()
    elif args.verify is not None:
        verify(args.verify)
    elif args.rendered:
        revs = revisions()
        apps = applications(revs, rendered=True)
        print("apps=" + json.dumps(apps, separators=(",", ":")))
        print("cnpg=" + str(f"{CNPG}/manifest.yaml" in revs.changed).lower())
        print("bootstrap=" + commit("HEAD"))
    else:
        offsite()
