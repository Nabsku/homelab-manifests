#!/usr/bin/env bash
set -euo pipefail

gh api "repos/$GITHUB_REPOSITORY/pulls/$PROMOTION" |
  jq -e --arg base "$BASE" --arg head "$CANDIDATE" --arg repo "$GITHUB_REPOSITORY" '
    .state == "open" and .draft == false and
    .base.ref == "environments/prod" and .base.sha == $base and
    .head.repo.full_name == $repo and
    .head.ref == "environments/prod-next/apps/paperless" and .head.sha == $head
  ' >/dev/null || { echo "Cannot confirm current Paperless promotion #$PROMOTION at $BASE → $CANDIDATE" >&2; exit 1; }
