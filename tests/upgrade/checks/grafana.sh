#!/usr/bin/env bash
set -euo pipefail

api=/api/v1/namespaces/monitoring/services/kube-prometheus-stack-grafana:http-web/proxy/api
kubectl get --raw "$api/health" | jq -e '.database == "ok"'
if [[ $1 == seed ]]; then
  # kubectl create --raw omits the JSON content type Grafana requires.
  kubectl proxy --unix-socket=grafana.sock &
  proxy=$!
  trap 'kill "$proxy"; wait "$proxy" || true' EXIT
  while [[ ! -S grafana.sock ]]; do
    kill -0 "$proxy"
    sleep 0.1
  done
  curl --unix-socket grafana.sock --fail-with-body --show-error --silent \
    --json @- "http://localhost$api/dashboards/db" <<'JSON'
{"dashboard":{"uid":"replay","title":"Replay dashboard","panels":[]}}
JSON
fi
kubectl get --raw "$api/dashboards/uid/replay" |
  jq -e '.dashboard.uid == "replay" and .dashboard.title == "Replay dashboard"'
