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
       (($app.spec.syncPolicy // {}) as $policy |
        $policy != {} and $policy != {syncOptions:["RespectIgnoreDifferences=true"]} and
        $policy != {syncOptions:["ServerSideApply=true","RespectIgnoreDifferences=true"]}) or
       (($app.spec // {} | del(.ignoreDifferences, .syncPolicy)) as $spec |
        $spec != {} and $spec != {destination: {namespace: $ns}})
    then error("Unsupported replay configuration or Application override in " + $path)
    else {path: $path, name: $app.name, namespace: $ns} end')
  name=$(jq -er .name <<<"$app")
  if [[ $mode == rendered ]]; then
    inputs=("$path/manifest.yaml")
  else
    inputs=("$path/" "cluster/projects/$name.yaml" platform/argocd/ "cluster/applicationsets/${path%%/*}.yaml")
    if [[ $(yq '.spec.ignoreDifferences | length' "$path/app.yaml") -gt 0 ]]; then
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
    # run.sh checks the exact override list against the rendered Rollouts before syncing.
    if ! git show "$head:$path/app.yaml" | yq -o=json | jq -se \
      --argjson trusted "$(yq -o=json "$path/app.yaml")" '
        ($trusted.spec.syncPolicy.syncOptions // ["RespectIgnoreDifferences=true"]) as $options |
        length == 1 and (.[0] | del(.spec.ignoreDifferences)) ==
          ($trusted | del(.spec.ignoreDifferences) | .spec.syncPolicy = {syncOptions:$options}) and
        (.[0].spec.ignoreDifferences | type == "array" and length > 0 and
          all(.[]; .jsonPointers == ["/spec/replicas"] or .jsonPointers == ["/spec/selector/rollouts-pod-template-hash"]))' >/dev/null; then
      echo "$path: changed Application descriptor is unsupported" >&2
      exit 1
    fi
  fi
  echo "$path: selected by $changes" >&2
  selected+=("$app")
done
printf '%s\n' "${selected[@]-}" | jq -sc .
