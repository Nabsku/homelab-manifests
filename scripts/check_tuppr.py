"""Check forward Kubernetes minor changes against the base branch's talosctl."""

import os
import re
import subprocess
from pathlib import Path


ROOT = Path("platform/tuppr-upgrades")


def fetch(repo: str, tag: str, path: str) -> str:
    if not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        raise ValueError(f"Expected a release tag, got {tag!r}")
    url = f"https://raw.githubusercontent.com/siderolabs/{repo}/{tag}/{path}"
    return subprocess.check_output(
        ["curl", "-fsS", "--retry", "2", "--max-time", "15", url], text=True
    )


def minor(version: str) -> tuple[int, int]:
    major, minor, _ = map(int, version.removeprefix("v").split("."))
    return major, minor


def check(current: str, target: str, talos: str) -> None:
    if minor(target) <= minor(current):
        return
    path = "->".join(f"{a}.{b}" for a, b in (minor(current), minor(target)))
    module = fetch("talos", talos, "go.mod")
    deps = re.findall(r"(?m)^\s*github\.com/siderolabs/go-kubernetes\s+(v\S+)", module)
    if len(deps) != 1 or re.search(r"go-kubernetes[^\n]*=>", module):
        raise ValueError(f"Cannot determine go-kubernetes for Talos {talos}")
    source = fetch("go-kubernetes", deps[0], "kubernetes/upgrade/path.go")
    # Only accept literal cases in Path.IsSupported that return true.
    cases = re.search(
        r'func \(p \*Path\) IsSupported\(\) bool\s*\{\s*switch p\.String\(\)\s*\{\s*case\s*'
        r'((?:"[0-9.]+->[0-9.]+"[,\s]*)+):\s*return true\b', source,
    )
    print(f"Checking {path} with talosctl {talos} (go-kubernetes {deps[0]})")
    if not cases or f'"{path}"' not in cases[1]:
        raise ValueError(f"Cannot verify {path} with talosctl {talos}. Check Talos support before upgrading.")


def version(component: str, base: str = "") -> str:
    file = ROOT / f"{component}-upgrade.yaml"
    data = subprocess.check_output(["git", "show", f"{base}:{file}"]) if base else file.read_bytes()
    return subprocess.check_output(["yq", "-er", f".spec.{component}.version", "-"], input=data).decode().strip()


if __name__ == "__main__":
    base = os.environ.get("BASE", "HEAD")
    if ROOT.is_dir() and not base.startswith("origin/environments/"):
        target = version("kubernetes")
        tag = subprocess.check_output(
            ["yq", "-er", ".image.tag", "platform/descheduler/values.yaml"], text=True
        ).split("@")[0]
        if minor(tag)[1] > minor(target)[1]:
            raise ValueError(f"Descheduler {tag} is ahead of Kubernetes {target}")
        check(version("kubernetes", base), target, version("talos", base))
