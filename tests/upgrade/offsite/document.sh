# Appended to the Paperless TLS, migration and tag check for offsite upgrades.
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
kubectl -n paperless exec deploy/paperless -c paperless -- env PHASE="$phase" python manage.py shell -c '
import hashlib
import os
import time
from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from rest_framework.test import APIRequestFactory, force_authenticate
from documents.models import Document
from documents.views import PostDocumentView

raw = b"Synthetic staging invoice PAPERLESSREPLAY817\nFor disposable integration testing only.\n"
if os.environ["PHASE"] == "seed":
    user = get_user_model().objects.create_superuser(
        username="replay", email="replay@example.invalid", password=None,
    )
    request = APIRequestFactory().post(
        "/api/documents/post_document/",
        {"document": SimpleUploadedFile("invoice.txt", raw, content_type="text/plain"),
         "title": "Staging invoice"},
        format="multipart", HTTP_HOST="localhost",
    )
    force_authenticate(request, user=user)
    response = PostDocumentView.as_view()(request)
    if response.status_code != 200:
        raise RuntimeError(f"Upload failed: {response.status_code} {response.data}")
    print("Upload accepted", response.data, flush=True)
    # Chainsaw bounds this step, including the consumer wait.
    while not Document.objects.filter(title="Staging invoice").exists():
        time.sleep(1)

doc = Document.objects.get(title="Staging invoice")
original = doc.source_path.read_bytes()
if original != raw or "PAPERLESSREPLAY817" not in doc.content:
    raise RuntimeError("Stored original or extracted content mismatch")
print("Readback", doc.pk, hashlib.sha256(original).hexdigest())
' | grep '^Readback ' | tee "$REPLAY_REPORT/$phase.digest"

if [[ $phase == verify ]]; then
  diff "$REPLAY_REPORT/seed.pvc" "$REPLAY_REPORT/verify.pvc"
  diff "$REPLAY_REPORT/seed.digest" "$REPLAY_REPORT/verify.digest"
fi
