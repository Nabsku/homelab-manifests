#!/usr/bin/env bash
set -euo pipefail

collect_once() (
  umask 077
  directory=$1
  temporary="$(mktemp -d "$directory/.scan.XXXXXX")"
  trap 'rm -rf "$temporary"' EXIT
  started=$SECONDS
  success=0
  total_bytes=0 total_count=0 longhorn_bytes=0 longhorn_count=0 cnpg_bytes=0 cnpg_count=0

  # Text queries run once per page. Sum every page; never cap the inventory.
  # shellcheck disable=SC2016 # Backticks are JMESPath JSON literals.
  if aws s3api list-object-versions \
    --bucket nb-hl-backups \
    --endpoint-url https://s3.us-east-005.backblazeb2.com \
    --output text \
    --query '[
      sum(Versions[].Size || `[]`), length(Versions || `[]`),
      sum(Versions[?starts_with(Key, `"longhorn/"`)].Size || `[]`),
      length(Versions[?starts_with(Key, `"longhorn/"`)] || `[]`),
      sum(Versions[?starts_with(Key, `"cnpg/"`)].Size || `[]`),
      length(Versions[?starts_with(Key, `"cnpg/"`)] || `[]`),
      length(Versions[?Size >= `0`] || `[]`)
    ]' >"$temporary/pages" 2>/dev/null; then
    success=1
    pages=0
    while read -r bytes count longhorn_size longhorn_versions cnpg_size cnpg_versions sized_count extra; do
      # Projection drops missing sizes; require a nonnegative size for every version.
      if [[ -n "$extra" || "$sized_count" != "$count" ]]; then success=0; break; fi
      for value in "$bytes" "$count" "$longhorn_size" "$longhorn_versions" "$cnpg_size" "$cnpg_versions" "$sized_count"; do
        if [[ ! "$value" =~ ^[0-9]+$ ]]; then success=0; break; fi
      done
      if (( ! success )); then break; fi
      total_bytes=$((total_bytes + 10#$bytes))
      total_count=$((total_count + 10#$count))
      longhorn_bytes=$((longhorn_bytes + 10#$longhorn_size))
      longhorn_count=$((longhorn_count + 10#$longhorn_versions))
      cnpg_bytes=$((cnpg_bytes + 10#$cnpg_size))
      cnpg_count=$((cnpg_count + 10#$cnpg_versions))
      pages=$((pages + 1))
    done <"$temporary/pages"
    if (( pages == 0 || ! success )); then
      success=0
      printf '%s\n' 'B2 usage scan returned invalid aggregates; previous totals retained. Check the CLI query and API response format.' >&2
    fi
  else
    result=$?
    printf 'B2 usage scan failed (AWS CLI exit %s); previous totals retained. Check listing permissions, endpoint connectivity and TLS.\n' "$result" >&2
  fi

  if (( success )); then
    {
      printf 'backblaze_b2_stored_bytes{bucket="nb-hl-backups",prefix="%s"} %s\n' \
        "" "$total_bytes" "longhorn/" "$longhorn_bytes" "cnpg/" "$cnpg_bytes"
      printf 'backblaze_b2_object_versions{bucket="nb-hl-backups",prefix="%s"} %s\n' \
        "" "$total_count" "longhorn/" "$longhorn_count" "cnpg/" "$cnpg_count"
      printf 'backblaze_b2_last_success_timestamp_seconds{bucket="nb-hl-backups"} %s\n' "$(date +%s)"
    } >"$temporary/success"
    mv "$temporary/success" "$directory/.last-success.prom"
  fi
  {
    printf '# TYPE %s gauge\n' backblaze_b2_stored_bytes backblaze_b2_object_versions \
      backblaze_b2_last_success_timestamp_seconds backblaze_b2_collection_success backblaze_b2_collection_duration_seconds
    if [[ -f "$directory/.last-success.prom" ]]; then
      cat "$directory/.last-success.prom"
    else
      printf 'backblaze_b2_last_success_timestamp_seconds{bucket="nb-hl-backups"} 0\n'
    fi
    printf 'backblaze_b2_collection_success{bucket="nb-hl-backups"} %s\n' "$success"
    printf 'backblaze_b2_collection_duration_seconds{bucket="nb-hl-backups"} %s\n' "$((SECONDS - started))"
  } >"$temporary/metrics"
  mv "$temporary/metrics" "$directory/metrics"
)

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  while :; do
    collect_once /metrics
    # Storage inventory follows the existing daily backup workload, not scrapes.
    sleep 86400
  done
fi
