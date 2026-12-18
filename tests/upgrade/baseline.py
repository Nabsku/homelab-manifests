"""Check whether the tested production inputs are still current."""

import argparse
import subprocess

from offsite.selection import commit, git

CNPG = "platform/cloudnative-pg"


def podmonitor(rev: str) -> bytes:
    manifest = git("show", f"{rev}:platform/kube-prometheus-stack/manifest.yaml")
    return subprocess.check_output(["yq", "-e", "--from-file", "tests/upgrade/podmonitor.yq", "-"], input=manifest)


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
    if path == CNPG and podmonitor(tested) != podmonitor(current):
        stale("PodMonitor CRD")
    print(f"{path} replay inputs unchanged: {tested} -> {current}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tested", type=commit)
    parser.add_argument("current", type=commit)
    parser.add_argument("path", nargs="?", default=CNPG)
    check(**vars(parser.parse_args()))
