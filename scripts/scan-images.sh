#!/usr/bin/env bash
# Usage: scripts/scan-images.sh OUTPUT_DIRECTORY
# Scans every image in the rendered manifests with Grype. Findings are reported,
# not enforced; the script fails only when an image cannot be scanned.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$1"
output="$(cd "$1" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir "$tmp/rendered"
"$root/scripts/render.sh" "$tmp/rendered"
yq eval-all --no-doc '
  (.. | select(tag == "!!map") | (.containers[]?, .initContainers[]?) | select(tag == "!!map") | .image),
  (select(.kind == "Cluster") | .spec.imageName),
  (select(.kind == "Prometheus" or .kind == "Alertmanager") | .spec.image)
' "$tmp"/rendered/*.yaml "$root"/platform/cilium/bootstrap/*.yaml |
  grep -v '^null$' | sort -u >"$output/images.txt"

grype db update
summary="$output/summary.md"
{
  printf '| Image | Critical | High | Fixable critical/high | Total |\n'
  printf '| --- | ---: | ---: | ---: | ---: |\n'
} >"$summary"
failed=0
index=0
while IFS= read -r image; do
  index=$((index + 1))
  report="$output/$index.json"
  printf 'scan: %s\n' "$image"
  if ! grype --from registry --platform linux/amd64 --output json --file "$report" "$image" </dev/null; then
    printf '| %s | scan failed | | | |\n' "$image" >>"$summary"
    failed=$((failed + 1))
    continue
  fi
  yq -p json -o tsv '[
    "\(.source.target.userInput)",
    ([.matches[] | select(.vulnerability.severity == "Critical")] | length),
    ([.matches[] | select(.vulnerability.severity == "High")] | length),
    ([.matches[] | select((.vulnerability.severity == "Critical" or .vulnerability.severity == "High") and .vulnerability.fix.state == "fixed")] | length),
    (.matches | length)
  ]' "$report" | awk -F '\t' '{ printf "| %s | %s | %s | %s | %s |\n", $1, $2, $3, $4, $5 }' >>"$summary"
done <"$output/images.txt"

printf '\n%s images, %s not scanned.\n' "$index" "$failed" >>"$summary"
cat "$summary"
((failed == 0))
