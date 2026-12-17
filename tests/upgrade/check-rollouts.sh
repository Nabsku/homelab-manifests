#!/usr/bin/env bash
set -euo pipefail

namespace=$(jq -er .namespace "$ROLLOUTS_JSON")
ns=(kubectl -n "$namespace")
jq -er '.rollouts[]' "$ROLLOUTS_JSON" | while read -r name; do
  echo "Checking Rollout $namespace/$name ($1)"
  rollout=$("${ns[@]}" get rollout "$name" --ignore-not-found -o json)
  # Only the rendered baseline may still be a plain Deployment during adoption.
  if [[ -z $rollout && $1 == seed && -d replay ]]; then
    continue
  fi
  hash=$(jq -er '.status | select(.phase == "Healthy" and .stableRS == .currentPodHash and
    .blueGreen.activeSelector == .stableRS) | .stableRS' <<<"$rollout")
  active=$(jq -er '.spec.strategy.blueGreen.activeService' <<<"$rollout")
  "${ns[@]}" get endpointslices -l "kubernetes.io/service-name=$active" -o json |
    jq -e --arg prefix "$name-$hash-" '
      [.items[].endpoints[] | select(.conditions.ready) | .targetRef.name] |
      length > 0 and all(startswith($prefix))'
  if [[ $1 == seed ]]; then
    echo "$hash" > "baseline-$name"
  elif [[ -f baseline-$name && $(<"baseline-$name") != "$hash" ]]; then
    # The initial stable revision does not run pre-promotion analysis.
    jq -e '.status.blueGreen.prePromotionAnalysisRunStatus.status == "Successful"' <<<"$rollout"
  fi
done
