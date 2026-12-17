#!/usr/bin/env bash
set -euo pipefail

kubectl -n paperless exec deploy/paperless -c paperless -- env PHASE="$1" python manage.py shell -c '
import os
from django.db import connection
from django.db.migrations.executor import MigrationExecutor
from documents.models import Tag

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
'
