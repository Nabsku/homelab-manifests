#!/usr/bin/env bash
# Run from the repository root with: mise exec aqua:kyverno/chainsaw@0.2.15 -- bash tests/argocd-upgrade/run.sh
set -euo pipefail

baseline=be2cea976958b84757c596ee20f94beb764ffc76
work=$(mktemp -d)
export KUBECONFIG="$work/config"
name=argo-upgrade-$(basename "$work" | tr '[:upper:].' '[:lower:]-')
cleanup() {
  kind delete cluster --name "$name" --kubeconfig "$KUBECONFIG" || return 1
  rm -rf "$work"
}
trap cleanup EXIT

# Keep the report outside the cluster and the temporary checkout.
report=$(mktemp -d)
echo "Report directory: $report"
git archive "$baseline" platform/argocd cluster/{applications,projects}/argocd.yaml | tar -x -C "$work"
cp tests/argocd-upgrade/overlay.yaml "$work/"
cp tests/argocd-upgrade/replay.yaml "$work/chainsaw-test.yaml"
cd "$work"
# Neither External Secrets nor the Grafana operator is installed in kind.
BASELINE="$baseline" yq '.spec.source.targetRevision = strenv(BASELINE) |
    .spec.source.kustomize = load("overlay.yaml")' cluster/applications/argocd.yaml > application.yaml
cat overlay.yaml >> platform/argocd/kustomization.yaml
kustomize build --enable-helm platform/argocd > bootstrap.yaml

kind create cluster --name "$name" --kubeconfig "$KUBECONFIG"
kubectl create namespace argocd
kubectl create namespace monitoring
kubectl apply --server-side -f bootstrap.yaml
kubectl apply -f cluster/projects/argocd.yaml -f application.yaml
chainsaw test --test-dir . --namespace argocd --skip-delete \
  --set-string "baseline=$baseline" --report-format JUNIT-STEP --report-path "$report"
