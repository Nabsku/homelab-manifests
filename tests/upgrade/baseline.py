"""Check whether the tested production inputs are still current."""

import argparse
import os

from offsite.commands import read, run
from offsite.selection import CNPG, commit, git

MONITORING = "platform/kube-prometheus-stack"
MONITORS = {CNPG: "PodMonitor", "platform/cert-manager": "ServiceMonitor"}


def monitor_crd(manifest: bytes, kind: str) -> bytes:
    name = f"{kind.lower()}s.monitoring.coreos.com"
    query = f'select(.kind == "CustomResourceDefinition" and .metadata.name == "{name}")'
    return read("yq", "-e", query, "-", data=manifest)


def rendered_monitor(rev: str, kind: str) -> bytes:
    return monitor_crd(git("show", f"{rev}:{MONITORING}/manifest.yaml"), kind)


def blob(rev: str, file: str) -> str:
    return git("rev-parse", "--verify", f"{rev}:{file}").decode().strip()


def check(tested: str, current: str, path: str) -> None:
    def stale(name: str) -> None:
        raise SystemExit(
            f"{name} changed between {tested} and {current}. Update the proposal branch and replay the upgrade."
        )

    for app in [path, CNPG] if path == "apps/paperless" else [path]:
        file = f"{app}/manifest.yaml"
        if blob(tested, file) != blob(current, file):
            stale(file)
    kind = MONITORS.get(path)
    if kind and rendered_monitor(tested, kind) != rendered_monitor(current, kind):
        stale(f"{kind} CRD")
    print(f"{path} replay inputs unchanged: {tested} -> {current}")


def check_bootstrap(path: str, project: str) -> None:
    inputs = [
        f"{path}/app.yaml",
        f"{path}/replay.yaml",
        f"cluster/projects/{project}.yaml",
        "platform/argocd/",
        "cluster/projects/argocd.yaml",
        "cluster/applications/argocd.yaml",
        "tests/upgrade/",
        "mise.toml",
    ]
    if os.environ["USED_ROLLOUTS"] == "true":
        inputs.append("platform/argo-rollouts/")
    git("fetch", "--no-tags", "--depth=1", "origin", "refs/heads/main")
    run("git", "diff", "--exit-code", "--name-only", "HEAD", "FETCH_HEAD", "--", *inputs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tested", type=commit)
    parser.add_argument("current", type=commit)
    parser.add_argument("path", nargs="?", default=CNPG)
    parser.add_argument("--project")
    args = parser.parse_args()
    check(args.tested, args.current, args.path)
    if args.project is not None:
        check_bootstrap(args.path, args.project)
