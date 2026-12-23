#!/usr/bin/env bash
set -euo pipefail

if [[ $1 == seed ]]; then
  kubectl apply --server-side -f approver.yaml
  kubectl wait --for=condition=Established crd/certificaterequestpolicies.policy.cert-manager.io --timeout=30s
  kubectl -n cert-manager rollout status deployment/cert-manager-approver-policy --timeout=90s
  kubectl wait --for=jsonpath='{.webhooks[0].clientConfig.caBundle}' \
    validatingwebhookconfiguration/cert-manager-approver-policy --timeout=30s
  kubectl create -f - <<'EOF'
apiVersion: policy.cert-manager.io/v1alpha1
kind: CertificateRequestPolicy
metadata:
  name: replay
spec:
  selector:
    namespace:
      matchNames: [default]
    issuerRef:
      group: cert-manager.io
      kind: Issuer
      name: replay
  allowed:
    isCA: false
    dnsNames:
      required: true
      values: [replay.invalid]
    usages: [digital signature, key encipherment]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: replay
  namespace: default
rules:
  - apiGroups: [policy.cert-manager.io]
    resources: [certificaterequestpolicies]
    resourceNames: [replay]
    verbs: [use]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: replay
  namespace: default
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: replay
subjects:
  - kind: ServiceAccount
    name: cert-manager
    namespace: cert-manager
---
apiVersion: cert-manager.io/v1
kind: Issuer
metadata:
  name: replay
  namespace: default
spec:
  selfSigned: {}
EOF
  kubectl wait --for=condition=Ready certificaterequestpolicy/replay --timeout=45s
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
args=$(kubectl -n cert-manager get deployment cert-manager -o jsonpath='{.spec.template.spec.containers[0].args}')
if [[ $args == *--controllers=-certificaterequests-approver* ]]; then
  kubectl -n default get certificaterequests -o json | yq -e '
    .items[] | select(.metadata.ownerReferences[].name == "replay-'"$1"'") |
    .status.conditions[] | select(.type == "Approved" and .status == "True") | .reason == "policy.cert-manager.io"
  ' -
fi
if [[ -n ${REPLAY_REPORT:-} ]]; then
  sha256sum issued.crt > "$REPLAY_REPORT/$1.digest"
  if [[ $1 == verify ]]; then
    [[ $(<"$REPLAY_REPORT/seed.digest") != "$(<"$REPLAY_REPORT/verify.digest")" ]] ||
      { echo "Expected a newly issued certificate" >&2; exit 1; }
  fi
fi
