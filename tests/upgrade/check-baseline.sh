#!/usr/bin/env bash
# From the repository root: mise exec -- bash tests/upgrade/check-baseline.sh TESTED_BASE CURRENT_PROD [APP_PATH]
set -euo pipefail

tested=$(git rev-parse --verify --end-of-options "${1:?missing tested base}^{commit}")
current=$(git rev-parse --verify --end-of-options "${2:?missing current production revision}^{commit}")

podmonitor() {
  git show "$1:platform/kube-prometheus-stack/manifest.yaml" |
    yq -e --from-file tests/upgrade/podmonitor.yq - | git hash-object --stdin
}

stale() {
  echo "$1 changed between $tested and $current. Update the proposal branch and replay the upgrade." >&2
  exit 1
}

check_manifest() {
  local manifest=$1/manifest.yaml before after
  before=$(git rev-parse --verify "$tested:$manifest")
  after=$(git rev-parse --verify "$current:$manifest")
  [[ $before == "$after" ]] || stale "$manifest"
}

path=${3:-platform/cloudnative-pg}
check_manifest "$path"
if [[ $path == apps/paperless ]]; then
  check_manifest platform/cloudnative-pg
elif [[ $path == platform/cloudnative-pg ]]; then
  before=$(podmonitor "$tested")
  after=$(podmonitor "$current")
  [[ $before == "$after" ]] || stale "PodMonitor CRD"
fi
echo "$path replay inputs unchanged: $tested -> $current"
