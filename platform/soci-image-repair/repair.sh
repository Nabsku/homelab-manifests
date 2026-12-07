#!/bin/sh
# Remove cached images that the SOCI snapshotter cannot unpack because their
# layer blobs are gone. containerd keeps such images registered, so kubelet
# never pulls them again and container creation fails. Once the image is
# removed, kubelet pulls it fully the next time a pod needs it.
set -eu -o pipefail

ctr() {
  command ctr --address /run/containerd/containerd.sock --namespace k8s.io "$@"
}

# STATUS reads "incomplete (n/m)" and UNPACKED is the last column.
broken_refs() {
  ctr images check --snapshotter soci |
    awk 'NR > 1 && $4 == "incomplete" && $NF == "false" { print $1 }' |
    sort -u
}

active_ingests() {
  ctr content active | awk 'NR > 1' | wc -l
}

while true; do
  broken_refs >/tmp/first
  sleep "$CONFIRM_SECONDS"
  if [ "$(active_ingests)" -gt 0 ]; then
    echo "skipped: image downloads in progress"
  else
    broken_refs >/tmp/second
    comm -12 /tmp/first /tmp/second >/tmp/confirmed
    echo "broken images: $(wc -l </tmp/confirmed) (dry run: $DRY_RUN)"
    while IFS= read -r ref; do
      if [ "$DRY_RUN" = true ]; then
        echo "would remove $ref"
      else
        ctr images rm "$ref" >/dev/null
        echo "removed $ref"
      fi
    done </tmp/confirmed
  fi
  sleep "$INTERVAL_SECONDS"
done
