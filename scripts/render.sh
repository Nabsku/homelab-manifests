#!/usr/bin/env bash
# Usage: scripts/render.sh OUTPUT_DIRECTORY
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output="$(cd "$1" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$root"

# Helm downloads charts next to each Kustomization, so render from a copy.
cp -R apps cluster components platform "$tmp/"
while IFS= read -r kustomization; do
  directory="${kustomization%/kustomization.yaml}"
  printf 'render: %s\n' "$directory"
  kustomize build "$tmp/$directory" --enable-helm --helm-kube-version 1.37.4 >"$output/${directory//\//-}.yaml"
done < <(find apps cluster platform -name kustomization.yaml -type f | sort)
