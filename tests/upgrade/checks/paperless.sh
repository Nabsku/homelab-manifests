#!/usr/bin/env bash
set -euo pipefail

kubectl -n paperless exec deploy/paperless -c paperless -- env PHASE="$1" python manage.py shell -c '
import os
from documents.models import Tag

if os.environ["PHASE"] == "seed":
    Tag.objects.create(name="Replay invoice")
Tag.objects.get(name="Replay invoice")
'
