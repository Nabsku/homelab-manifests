#!/usr/bin/env bash
set -euo pipefail

check="$(cd "$(dirname "$0")/.." && pwd)/freshness.py"
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
cd "$repo"
git init -q
mkdir -p terraform/infisical/modules terraform/zitadel .github/workflows
inputs=(terraform/infisical/modules/access.tf terraform/zitadel/oidc-folders.json .github/workflows/infisical.yml)
touch "${inputs[@]}"
printf '[tools]\nopentofu = "1.13.12"\n' > mise.toml
git add .
base=$(git write-tree)
printf 'helm = "4.3.3"\n' >> mise.toml
touch unrelated.yaml
git add .
python3 "$check" "$base" "$(git write-tree)"

for file in "${inputs[@]}" mise.toml; do
  git read-tree "$base"
  if [[ "$file" == mise.toml ]]; then
    printf '[tools]\nopentofu = "1.13.13"\n' > "$file"
    git add "$file"
  else
    git rm -q --cached "$file"
  fi
  if python3 "$check" "$base" "$(git write-tree)" > result 2>&1; then
    echo "Accepted changed input: $file" >&2
    exit 1
  fi
  grep -Fq "$file" result || { cat result; exit 1; }
done
