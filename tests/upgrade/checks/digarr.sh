#!/usr/bin/env bash
set -euo pipefail

# Use the loopback proxy identity configured by the replay, not an external IdP.
probe=$(<"${0%.sh}.js")
kubectl -n digarr exec deploy/digarr -c digarr -- bun -e "$probe" "$1"
