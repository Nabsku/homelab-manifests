import os
import time
from email.message import EmailMessage
from email.policy import SMTP

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from django.db import connection
from django.db.migrations.executor import MigrationExecutor
from documents.models import Document, Tag
from documents.views import PostDocumentView
from rest_framework.test import APIRequestFactory, force_authenticate

if connection.vendor != "postgresql":
    raise RuntimeError("Paperless must use PostgreSQL")
with connection.cursor() as cursor:
    cursor.execute("SELECT ssl FROM pg_stat_ssl WHERE pid = pg_backend_pid()")
    if cursor.fetchone() != (True,):
        raise RuntimeError("Paperless must connect over TLS")
executor = MigrationExecutor(connection)
if executor.migration_plan(executor.loader.graph.leaf_nodes()):
    raise RuntimeError("Paperless has pending migrations")

if os.environ["PHASE"] == "seed":
    Tag.objects.create(name="Replay invoice")
Tag.objects.get(name="Replay invoice")

# The production baseline predates the converters on their first promotion.
if settings.TIKA_ENABLED or os.environ["PHASE"] == "verify":
    if not settings.TIKA_ENABLED:
        raise RuntimeError("Email conversion is disabled on the candidate")
    phase = os.environ["PHASE"]
    marker = f"REPLAYHTML817{phase}"
    mail = EmailMessage()
    mail["From"] = "sender@example.invalid"
    mail["To"] = "recipient@example.invalid"
    mail["Date"] = "Mon, 01 Jan 2024 12:00:00 +0000"
    mail["Subject"] = f"Synthetic receipt {phase}"
    mail.set_content(f"<html><body><p>{marker}</p></body></html>", subtype="html")
    raw = mail.as_bytes(policy=SMTP)
    user = get_user_model().objects.create_superuser(
        username=f"mail-{phase}",
        email=f"mail-{phase}@example.invalid",
    )
    request = APIRequestFactory().post(
        "/api/documents/post_document/",
        {
            "document": SimpleUploadedFile("receipt.eml", raw, content_type="message/rfc822"),
            "title": mail["Subject"],
        },
        format="multipart",
        HTTP_HOST="localhost",
    )
    force_authenticate(request, user=user)
    response = PostDocumentView.as_view()(request)
    if response.status_code != 200:
        raise RuntimeError(f"EML upload failed: {response.status_code}")
    deadline = time.monotonic() + 100
    while not Document.objects.filter(title=mail["Subject"]).exists():
        if time.monotonic() >= deadline:
            raise RuntimeError(f"EML consumption timed out: {response.data}")
        time.sleep(1)
    doc = Document.objects.get(title=mail["Subject"])
    if doc.source_path.read_bytes() != raw or marker not in doc.content:
        raise RuntimeError("EML original or extracted HTML text mismatch")
    if not doc.archive_path or not doc.archive_path.read_bytes().startswith(b"%PDF-"):
        raise RuntimeError("Missing PDF archive")
    print("EML original, HTML extraction and PDF archive verified")
