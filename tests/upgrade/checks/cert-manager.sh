#!/usr/bin/env bash
set -euo pipefail

if [[ $1 == seed ]]; then
  kubectl create -f - <<'EOF'
apiVersion: cert-manager.io/v1
kind: Issuer
metadata:
  name: replay
  namespace: default
spec:
  selfSigned: {}
EOF
else
  kubectl -n default get secret replay-seed -o jsonpath='{.data.tls\.crt}' | cmp - issued.crt
fi

# Issue again after the upgrade, rather than only checking an old Ready condition.
kubectl create -f - <<EOF
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: replay-$1
  namespace: default
spec:
  secretName: replay-$1
  dnsNames: [replay.invalid]
  issuerRef:
    name: replay
EOF
kubectl -n default wait --for=condition=Ready "certificate/replay-$1" --timeout=3m
kubectl -n default get secret "replay-$1" -o jsonpath='{.data.tls\.crt}' > issued.crt
test -s issued.crt
if [[ -n ${REPLAY_REPORT:-} ]]; then
  sha256sum issued.crt > "$REPLAY_REPORT/$1.digest"
  if [[ $1 == verify ]]; then
    [[ $(<"$REPLAY_REPORT/seed.digest") != "$(<"$REPLAY_REPORT/verify.digest")" ]] ||
      { echo "Expected a newly issued certificate" >&2; exit 1; }
  fi
fi
