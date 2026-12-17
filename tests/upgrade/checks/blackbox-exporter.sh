#!/usr/bin/env bash
set -euo pipefail

# Probe the exporter itself so the request never leaves the pod.
kubectl get --raw '/api/v1/namespaces/monitoring/services/blackbox-exporter:http/proxy/probe?module=http_2xx&target=http://127.0.0.1:9115/-/healthy' |
  grep -Fx 'probe_success 1'
