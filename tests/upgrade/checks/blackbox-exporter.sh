#!/usr/bin/env bash
set -euo pipefail

if [[ -f rollouts.yaml ]]; then
  # Only the rendered baseline may still be a plain Deployment during adoption.
  ns=(kubectl -n monitoring)
  rollout=$("${ns[@]}" get rollout blackbox-exporter --ignore-not-found -o json)
  if [[ -z $rollout ]]; then
    [[ $1 == seed && -d replay ]]
  else
    hash=$(jq -er '.status | select(.phase == "Healthy" and .stableRS == .currentPodHash and
      .blueGreen.activeSelector == .stableRS) | .stableRS' <<<"$rollout")
    "${ns[@]}" get endpointslices -l kubernetes.io/service-name=blackbox-exporter -o json |
      jq -e --arg prefix "blackbox-exporter-$hash-" '
        [.items[].endpoints[] | select(.conditions.ready) | .targetRef.name] |
        length > 0 and all(startswith($prefix))'
    if [[ $1 == seed ]]; then
      echo "$hash" > baseline-hash
    elif [[ -f baseline-hash && $(<baseline-hash) != "$hash" ]]; then
      # The initial stable revision does not run pre-promotion analysis.
      jq -e '.status.blueGreen.prePromotionAnalysisRunStatus.status == "Successful"' <<<"$rollout"
    fi
  fi
fi

# Probe the exporter itself so the request never leaves the pod.
kubectl get --raw '/api/v1/namespaces/monitoring/services/blackbox-exporter:http/proxy/probe?module=http_2xx&target=http://127.0.0.1:9115/-/healthy' |
  grep -Fx 'probe_success 1'
