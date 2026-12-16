#!/usr/bin/env bash
# Read enrollment from the trusted checkout, not from either revision under test.
set -euo pipefail
base=$(git rev-parse --verify --end-of-options "${1:?missing base}^{commit}")
head=$(git rev-parse --verify --end-of-options "${2:?missing candidate}^{commit}")

shopt -s nullglob
selected=()
for config in apps/*/replay.yaml platform/*/replay.yaml; do
  path=${config%/*}
  app=$(yq -o=json "$path/app.yaml" "$config" | jq -cse --arg path "$path" '
    .[0] as $app | .[1] as $config |
    ($app.spec.destination.namespace // $app.name) as $ns |
    if length != 2 or ($config | keys) != ["kustomize"] or
       ($config.kustomize | type) != "object" or
       ($config.kustomize | keys - ["patches"]) != [] or
       ($app | keys - ["name", "promotion", "spec"]) != [] or
       ($app.name | type) != "string" or ($ns | type) != "string" or
       (($app | has("spec")) and $app.spec != {destination: {namespace: $ns}})
    then error("Unsupported replay configuration or Application override in " + $path)
    else {path: $path, name: $app.name, namespace: $ns} end')
  name=$(jq -er .name <<<"$app")
  changes=$(git diff --name-only --no-renames "$base" "$head" -- "$path/" \
    "cluster/projects/$name.yaml" platform/argocd/ tests/upgrade/ "cluster/applicationsets/${path%%/*}.yaml")
  if [[ -z $changes ]]; then
    echo "$path: no relevant changes" >&2
    continue
  fi
  # The same Application template is used on both sides.
  if ! git diff --quiet "$base" "$head" -- "$path/app.yaml" "cluster/applicationsets/${path%%/*}.yaml"; then
    echo "$path: changed Application template or descriptor is unsupported" >&2
    exit 1
  fi
  echo "$path: selected by $changes" >&2
  selected+=("$app")
done
printf '%s\n' "${selected[@]-}" | jq -sc .
