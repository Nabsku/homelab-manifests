#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
export GITHUB_SHA=reviewed APPROVED_PLAN=digest APPROVE_DESTROY=false

check() {
  local expected=$1 changes=$2 result
  if result=$(jq -ceS -f review.jq <<<"{\"resource_changes\":$changes}" 2>&1); then
    [[ "$expected" == ok ]] && return 0
  elif [[ "$expected" != ok && "$result" == *"$expected"* ]]; then
    return 0
  fi
  printf 'Expected %s for %s; got %s\n' "$expected" "$changes" "$result" >&2
  exit 1
}

check ok '[{"change":{"actions":["create"]}},{"change":{"actions":["update"]}}]'
check ok '[{"previous_address":"old","change":{"actions":["no-op"]}}]'
check "State migration" '[{"previous_address":"old","change":{"actions":["update"]}}]'
check "State migration" '[{"change":{"actions":["no-op"],"importing":{"id":"a"}}},{"change":{"actions":["create"]}}]'
check "Unsupported" '[{"change":{"actions":["forget"]}}]'
for actions in '["delete"]' '["delete","create"]' '["create","delete"]'; do
  plan="[{\"change\":{\"actions\":$actions}}]"
  check "Confirm" "$plan"
  APPROVED_PLAN="" check ok "$plan"
  APPROVE_DESTROY=true check ok "$plan"
done

export TF_VAR_project_id=homelab
preview='{"resource_changes":[{"address":"folder","change":{
  "importing":{"id":"a"},"actions":["update"],
  "before":{"id":"a","project_id":"homelab","environment_slug":"prod","path":"/kubernetes/Executor","force_delete":null},
  "after":{"id":"a","project_id":"homelab","environment_slug":"prod","force_delete":false}
}}]}'
review_import() {
  jq -ceS --arg folder folder -f executor-import.jq
}
review_import <<<"$preview" | jq -e '.changes[0].change.importing.id == "a"' >/dev/null
for mutation in '.change.after.force_delete=true' '.change.after.name="other"' '.change.importing.id="b"' '.change.before.path="/other"'; do
  if jq ".resource_changes[0] |= ($mutation)" <<<"$preview" | review_import 2>/dev/null; then
    echo "Unexpected import accepted: $mutation" >&2
    exit 1
  fi
done
