#!/usr/bin/env bash
set -euo pipefail

check() {
  jq -se --arg namespace demo --argjson app "$1" -f tests/upgrade/rollouts.jq
}

# These names deliberately differ from each other and from the application.
rollout='{"apiVersion":"argoproj.io/v1alpha1","kind":"Rollout","metadata":{"name":"api"},
  "spec":{"workloadRef":{"apiVersion":"apps/v1","kind":"Deployment","name":"worker"},
          "strategy":{"blueGreen":{"activeService":"live","previewService":"preview"}}}}'
app='{"name":"demo","spec":{"syncPolicy":{"syncOptions":["RespectIgnoreDifferences=true","ServerSideApply=true"]},
  "ignoreDifferences":[
    {"group":"","kind":"Service","name":"live","jsonPointers":["/spec/selector/rollouts-pod-template-hash"]},
    {"group":"","kind":"Service","name":"preview","jsonPointers":["/spec/selector/rollouts-pod-template-hash"]},
    {"group":"apps","kind":"Deployment","name":"worker","jsonPointers":["/spec/replicas"]}
  ]}}'

check '{"name":"demo"}' </dev/null | jq -e '.rollouts == [] and .overrides == {}'
ssa='{"name":"demo","spec":{"syncPolicy":{"syncOptions":["ServerSideApply=true"]}}}'
check "$ssa" </dev/null | jq -e --argjson app "$ssa" '.rollouts == [] and .overrides == $app.spec'
check "$app" <<<"$rollout" | jq -e --argjson app "$app" '
  .namespace == "demo" and .rollouts == ["api"] and .overrides == $app.spec'
for change in '.spec.ignoreDifferences[0].name="other"' '.spec.ignoreDifferences[2].jsonPointers=["/spec"]' '.spec.syncPolicy.automated.prune=true'; do
  if check "$(jq "$change" <<<"$app")" <<<"$rollout" >/dev/null 2>&1; then
    echo "Unexpectedly accepted $change" >&2
    exit 1
  fi
done
