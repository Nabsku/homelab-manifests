#!/usr/bin/env bash
set -euo pipefail

probe=$(<"${0%.sh}.py")
kubectl -n paperless exec deploy/paperless -c paperless -- env PHASE="$1" python manage.py shell -c "$probe"
