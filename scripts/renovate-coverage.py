#!/usr/bin/env python3
"""Fail when a pin in the repository is missing from Renovate's extracted dependencies.

Usage: scripts/renovate-coverage.py RENOVATE_EXTRACT_REPORT
"""
import json
import re
import subprocess
import sys
import tomllib

DIGEST = re.compile(r"sha256:[a-f0-9]{64}")
GIT_REF = re.compile(r"[?&]ref=([a-f0-9]{40})\b")
ACTION = re.compile(r"uses: [^@\s]+@([0-9a-f]{40})")
# Dashboards and lock files carry digests that are not image pins.
NOT_PINS = re.compile(r"(\.json$|\.lock\.hcl$|/uv\.lock$)")

report = json.load(open(sys.argv[1]))
digests, actions, charts, tools = set(), set(), set(), set()
git_refs = set()
mise_locks = set()
for repository in report["repositories"].values():
    for manager, package_files in repository["packageFiles"].items():
        for package_file in package_files:
            if manager == "mise":
                mise_locks.update(package_file.get("lockFiles", []))
            for dep in package_file.get("deps", []):
                for key in ("currentDigest", "currentValue", "replaceString"):
                    if isinstance(dep.get(key), str):
                        digests.update(DIGEST.findall(dep[key]))
                # A bare commit in currentValue does not identify a release to follow.
                if dep.get("currentDigest") and dep.get("currentValue"):
                    git_refs.add((package_file["packageFile"], dep["currentDigest"]))
                if manager == "github-actions" and dep.get("currentDigest"):
                    actions.add(dep["currentDigest"])
                if dep.get("depType") == "HelmChart":
                    charts.add((package_file["packageFile"], dep.get("depName"), dep.get("currentValue")))
                if manager == "mise":
                    tools.add((package_file["packageFile"], dep.get("depName")))

missing = []
files = subprocess.run(["git", "ls-files", "apps", "components", "platform", "cluster", "infrastructure", "terraform", ".github/workflows"],
                       check=True, capture_output=True, text=True).stdout.split()
for path in files:
    if path.endswith("/mise.lock"):
        if path not in mise_locks:
            missing.append(f"{path}: mise lockfile")
        continue
    if NOT_PINS.search(path):
        continue
    try:
        text = open(path, encoding="utf-8").read()
    except (UnicodeDecodeError, IsADirectoryError):
        continue
    missing += [f"{path}: image digest {d}" for d in sorted(set(DIGEST.findall(text)) - digests)]
    if path.startswith(".github/workflows/"):
        missing += [f"{path}: action {s}" for s in sorted(set(ACTION.findall(text)) - actions)]
    if path.endswith("kustomization.yaml"):
        for ref in GIT_REF.findall(text):
            if (path, ref) not in git_refs:
                missing.append(f"{path}: Git ref {ref} needs a tracked release tag and commit")
        helm_charts = json.loads(subprocess.run(["yq", "-o", "json", ".helmCharts // []", path],
                                                check=True, capture_output=True, text=True).stdout)
        for chart in helm_charts:
            if "version" in chart and (path, chart["name"], str(chart["version"])) not in charts:
                missing.append(f"{path}: Helm chart {chart['name']} {chart['version']}")

for path in ["mise.toml", *(p for p in files if p.endswith("/mise.toml"))]:
    with open(path, "rb") as config:
        for tool in tomllib.load(config).get("tools", {}):
            if (path, tool) not in tools:
                missing.append(f"{path}: tool {tool}")

for line in missing:
    print(f"Not tracked by Renovate: {line}", file=sys.stderr)
sys.exit(1 if missing else 0)
