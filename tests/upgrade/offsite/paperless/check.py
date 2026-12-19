import hashlib
import os
import time

from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from documents.models import Document
from documents.views import PostDocumentView
from rest_framework.test import APIRequestFactory, force_authenticate

raw = b"Synthetic staging invoice PAPERLESSREPLAY817\nFor disposable integration testing only.\n"
if os.environ["PHASE"] == "seed":
    user = get_user_model().objects.create_superuser(
        username="replay",
        email="replay@example.invalid",
        password=None,
    )
    request = APIRequestFactory().post(
        "/api/documents/post_document/",
        {"document": SimpleUploadedFile("invoice.txt", raw, content_type="text/plain"), "title": "Staging invoice"},
        format="multipart",
        HTTP_HOST="localhost",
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
