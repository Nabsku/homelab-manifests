#!/usr/bin/env bash
# Read enrollment from the trusted checkout, not from either revision under test.
set -euo pipefail
base=$(git rev-parse --verify --end-of-options "${1:?missing base}^{commit}")
head=$(git rev-parse --verify --end-of-options "${2:?missing candidate}^{commit}")
mode=${3:-source}
case "$mode" in
  source|rendered) ;;
  *) echo "Unsupported replay mode: $mode" >&2; exit 1 ;;
esac

shopt -s nullglob
rollout=$(yq -o=json tests/upgrade/blackbox-rollout.yaml)
selected=()
for config in apps/*/replay.yaml platform/*/replay.yaml; do
  path=${config%/*}
  app=$(yq -o=json "$path/app.yaml" "$config" | jq -cse --arg path "$path" --argjson rollout "$rollout" '
    .[0] as $app | .[1] as $config |
    ($app.spec.destination.namespace // $app.name) as $ns |
    if length != 2 or ($config | keys) != ["kustomize"] or
       ($config.kustomize | type) != "object" or
       ($config.kustomize | keys - ["patches"]) != [] or
       ($app | keys - ["name", "promotion", "spec"]) != [] or
       ($app.name | type) != "string" or ($ns | type) != "string" or
       (($app | has("spec")) and $app.spec != {destination: {namespace: $ns}} and
        ($path != "platform/blackbox-exporter" or $app.spec != ({destination: {namespace: "monitoring"}} + $rollout)))
    then error("Unsupported replay configuration or Application override in " + $path)
    else {path: $path, name: $app.name, namespace: $ns} end')
  name=$(jq -er .name <<<"$app")
  if [[ $mode == rendered ]]; then
    inputs=("$path/manifest.yaml")
  else
    inputs=("$path/" "cluster/projects/$name.yaml" platform/argocd/ "cluster/applicationsets/${path%%/*}.yaml")
    if [[ $path == platform/blackbox-exporter ]]; then
      inputs+=(platform/argo-rollouts/)
    fi
  fi
  changes=$(git diff --name-only --no-renames "$base" "$head" -- "${inputs[@]}")
  if [[ -z $changes ]]; then
    echo "$path: no relevant changes" >&2
    continue
  fi
  if [[ $mode == rendered ]]; then
    # Never claim coverage for a directory with other deployable inputs.
    for rev in "$base" "$head"; do
      files=$(git ls-tree --name-only "$rev:$path" | sed '/^README\.md$/d; /^hydrator\.metadata$/d')
      if [[ $files != manifest.yaml ]]; then
        echo "$rev:$path: expected only manifest.yaml besides hydration metadata, found: $files" >&2
        exit 1
      fi
    done
  elif ! git diff --quiet "$base" "$head" -- "cluster/applicationsets/${path%%/*}.yaml"; then
    echo "$path: changed Application template is unsupported" >&2
    exit 1
  elif ! git diff --quiet "$base" "$head" -- "$path/app.yaml"; then
    # Allow exactly the transition from Deployment to workloadRef, not arbitrary candidate overrides.
    if [[ $path != platform/blackbox-exporter ]] ||
       ! git show "$head:$path/app.yaml" | yq -o=json | jq -se --argjson rollout "$rollout" \
         --argjson trusted "$(yq -o=json "$path/app.yaml")" \
         'length == 1 and .[0] == ($trusted | .spec += $rollout)' >/dev/null; then
      echo "$path: changed Application descriptor is unsupported" >&2
      exit 1
    fi
  fi
  echo "$path: selected by $changes" >&2
  selected+=("$app")
done
printf '%s\n' "${selected[@]-}" | jq -sc .
