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

enrolled=$(yq -N 'select(has("replay")) | filename' apps/*/app.yaml platform/*/app.yaml)
selected=()
while IFS= read -r descriptor; do
  [[ -n $descriptor ]] || continue
  path=${descriptor%/*}
  configs=("$descriptor")
  if [[ -f $path/replay.yaml ]]; then configs+=("$path/replay.yaml"); fi
  app=$(yq -o=json "${configs[@]}" | jq -cse --arg path "$path" --argjson count "${#configs[@]}" '
    .[0] as $app | (if $count == 2 then .[1] else {kustomize:{}} end) as $config |
    ($app.spec.destination.namespace // $app.name) as $ns |
    if length != $count or ($app.replay != "local" and $app.replay != "offsite") or
       ($config | keys) != ["kustomize"] or
       ($config.kustomize | type) != "object" or
       ($config.kustomize | keys - ["patches"]) != [] or
       ($app | keys - ["name", "promotion", "replay", "spec"]) != [] or
       ($app.name | type) != "string" or ($ns | type) != "string" or
       (($app.spec // {} | del(.ignoreDifferences, .syncPolicy)) as $spec |
        $spec != {} and $spec != {destination: {namespace: $ns}})
    then error("Unsupported replay configuration or Application override in " + $path)
    else {path: $path, name: $app.name, namespace: $ns, replay: $app.replay} end')
  name=$(jq -er .name <<<"$app")
  if [[ $mode == rendered ]]; then
    inputs=("$path/manifest.yaml")
  else
    inputs=("$path/" "cluster/projects/$name.yaml" platform/argocd/ "cluster/applicationsets/${path%%/*}.yaml")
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
    # Keep identity, destination and apply mode trusted. rollouts.jq validates the overrides.
    if ! git show "$head:$path/app.yaml" | yq -o=json | jq -se \
      --argjson trusted "$(yq -o=json "$path/app.yaml")" '
        def identity: del(.spec.ignoreDifferences, .spec.syncPolicy) | if .spec == {} then del(.spec) else . end;
        def ssa: any(.spec.syncPolicy.syncOptions[]?; . == "ServerSideApply=true");
        length == 1 and (
          (.[0] | del(.replay)) == ($trusted | del(.replay)) or
          ((.[0] | identity) == ($trusted | identity) and
           (.[0] | ssa) == ($trusted | ssa) and (.[0].spec.ignoreDifferences | length > 0))
        )' >/dev/null; then
      echo "$path: changed Application descriptor is unsupported" >&2
      exit 1
    fi
  fi
  echo "$path: selected by $changes" >&2
  selected+=("$app")
done <<<"$enrolled"
printf '%s\n' "${selected[@]-}" | jq -sc .
