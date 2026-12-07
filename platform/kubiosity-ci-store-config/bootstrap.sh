#!/bin/sh
set -eu

# No shell tracing: the SDK obtains credentials only from the Job environment.
endpoint="${KRE_CI_STORE_ENDPOINT:?}"
bucket="kubiosity-ci"
attempt=0
until aws --endpoint-url "$endpoint" s3api head-bucket --bucket "$bucket" >/dev/null 2>&1; do
  if aws --endpoint-url "$endpoint" s3api create-bucket --bucket "$bucket" >/dev/null 2>&1; then
    break
  fi
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 120 ]; then
    echo 'CI store bootstrap failed: S3/bucket unavailable after 10 minutes' >&2
    exit 1
  fi
  sleep 5
done
aws --endpoint-url "$endpoint" s3api put-bucket-lifecycle-configuration \
  --bucket "$bucket" --lifecycle-configuration file:///config/lifecycle.json
aws --endpoint-url "$endpoint" s3api get-bucket-lifecycle-configuration --bucket "$bucket"
echo 'CI store bucket and lifecycle configured'
