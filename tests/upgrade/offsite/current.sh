#!/usr/bin/env bash
set -euo pipefail

gh api "repos/$GITHUB_REPOSITORY/pulls/$PROMOTION" |
  jq -e --arg base "$BASE" --arg head "$CANDIDATE" --arg repo "$GITHUB_REPOSITORY" '
    .state == "open" and .draft == false and
    .base.ref == "environments/prod" and .base.sha == $base and
    .head.repo.full_name == $repo and
    .head.ref == env.GITHUB_HEAD_REF and .head.sha == $head
  ' >/dev/null || { echo "Cannot confirm current promotion #$PROMOTION at $BASE → $CANDIDATE" >&2; exit 1; }
