#!/usr/bin/env bash
# Usage: bash scripts/image-list.sh RENDERED_DIRECTORY REPOSITORY_ROOT
set -euo pipefail
shopt -s nullglob
files=("$1"/*.yaml)
((${#files[@]})) || exit 1
yq eval-all --no-doc '
  (.. | select(tag == "!!map") | (.containers[]?, .initContainers[]?) | select(tag == "!!map") | .image),
  (select(.kind == "Cluster") | .spec.imageName),
  (select(.kind == "Prometheus" or .kind == "Alertmanager") | .spec.image)
' "${files[@]}" "$2"/platform/cilium/bootstrap/*.yaml |
  awk '$0 != "null"' | LC_ALL=C sort -u
