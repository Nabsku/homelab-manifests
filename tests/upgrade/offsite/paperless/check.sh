#!/usr/bin/env bash
set -euo pipefail

phase=$1
kubectl -n paperless get pods -l app.kubernetes.io/name=paperless -o json | jq -er '
  [.items[] | select(.metadata.deletionTimestamp == null)] |
  if length != 1 then error("expected one Paperless pod") else .[0] end |
  [.metadata.uid, (.spec.containers[] | select(.name == "paperless").image)] | @tsv
' > "$REPLAY_REPORT/$phase.pod"
read -r uid image < "$REPLAY_REPORT/$phase.pod"
if [[ $phase == seed ]]; then
  [[ $image == "$BASE_IMAGE" ]] || { echo "Expected $BASE_IMAGE, got $image" >&2; exit 1; }
else
  [[ $image == "$CANDIDATE_IMAGE" && $uid != "$(cut -f1 "$REPLAY_REPORT/seed.pod")" ]] ||
    { echo "Expected a new pod running $CANDIDATE_IMAGE, got $uid $image" >&2; exit 1; }
fi

kubectl -n paperless get pvc -o json | jq -er '
  [.items[] | select(.status.phase == "Bound") | [.metadata.name,.metadata.uid,.spec.volumeName]] |
  if length == 2 then sort[] | @tsv else error("Expected both Paperless claims bound") end
' > "$REPLAY_REPORT/$phase.pvc"

# Exercise the upload view and real asynchronous consumer without exposing a login.
probe=$(<"${0%.sh}.py")
kubectl -n paperless exec deploy/paperless -c paperless -- env PHASE="$phase" python manage.py shell -c "$probe" | grep '^Readback ' | tee "$REPLAY_REPORT/$phase.digest"

if [[ $phase == verify ]]; then
  diff "$REPLAY_REPORT/seed.pvc" "$REPLAY_REPORT/verify.pvc"
  diff "$REPLAY_REPORT/seed.digest" "$REPLAY_REPORT/verify.digest"
fi
