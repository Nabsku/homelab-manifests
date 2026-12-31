#!/usr/bin/env bash
set -euo pipefail
umask 077

root=$(cd -- "$(dirname -- "$0")" && pwd)
version=$(jq -er .version "$root/image.json")
archive_digest=$(jq -er .archive_sha256 "$root/image.json")
image_digest=$(jq -er .qcow2_sha256 "$root/image.json")
image="haos_ova-$version.qcow2"
archive="$image.xz"
cache=$(cd -- "$root/../.." && pwd)/.cache/haos
mkdir -p -- "$cache"
temp=$(mktemp -d "$cache/.image.XXXXXX")
trap 'rm -f -- "$temp/$archive" "$temp/$image"; rmdir -- "$temp"' EXIT

cd -- "$temp"
curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
  "https://github.com/home-assistant/operating-system/releases/download/$version/$archive" -o "$archive"
printf '%s  %s\n' "$archive_digest" "$archive" | shasum -a 256 -c -
xz --decompress -- "$archive"
printf '%s  %s\n' "$image_digest" "$image" | shasum -a 256 -c -
mv -- "$image" "$cache/$image"
printf 'Prepared %s\n' "$cache/$image"
