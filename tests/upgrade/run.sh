#!/usr/bin/env bash
# From the repository root: mise exec -- bash tests/upgrade/run.sh BASE HEAD COMPONENT
set -euo pipefail

baseline=$(git rev-parse --verify --end-of-options "${1:?missing base revision}^{commit}")
candidate=$(git rev-parse --verify --end-of-options "${2:?missing candidate revision}^{commit}")
component=${3:?missing component}
case "$component" in
  argocd|cloudnative-pg) ;;
  *) echo "Unsupported component: $component" >&2; exit 1 ;;
esac
controller_image() {
  git show "$1:platform/$component/values.yaml" | yq -e '(.controller.image // .image) | .repository + ":" + .tag'
}
baseline_image=$(controller_image "$baseline")
candidate_image=$(controller_image "$candidate")
echo "$component: $baseline ($baseline_image) -> $candidate ($candidate_image)"

report=$(mktemp -d)
echo "Report directory: $report"
if [[ -n ${GITHUB_OUTPUT:-} ]]; then
  echo "report=$report" >> "$GITHUB_OUTPUT"
fi
work=$(mktemp -d)
export KUBECONFIG="$work/config"
name=argo-upgrade-$(basename "$work" | tr '[:upper:].' '[:lower:]-')
cleanup() {
  if [[ $? -ne 0 && -s $KUBECONFIG ]]; then
    kubectl get pods,applications -A -o wide > "$report/status.txt" || true
    kubectl get events -A --sort-by=.metadata.creationTimestamp > "$report/events.txt" || true
  fi
  kind delete cluster --name "$name" --kubeconfig "$KUBECONFIG" || return 1
  rm -rf "$work"
}
trap cleanup EXIT

git archive "$baseline" platform/argocd cluster/{applications,projects}/argocd.yaml \
  "cluster/projects/$component.yaml" | tar -x -C "$work"
cp tests/upgrade/overlay.yaml "$work/"
cp "tests/upgrade/$component.yaml" "$work/chainsaw-test.yaml"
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
# Fresh CRDs can still have null conditions, which kubectl wait treats as an error.
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=3m
kubectl wait --for=condition=Established crd/appprojects.argoproj.io crd/applications.argoproj.io
# Discover the new APIs without reusing the pre-bootstrap discovery cache.
kubectl --cache-dir="$work/discovery" apply -f cluster/projects/ -f application.yaml
chainsaw test --test-dir . --namespace argocd --skip-delete \
  --set-string "baseline=$baseline,candidate=$candidate" \
  --set-string "baselineImage=$baseline_image,candidateImage=$candidate_image" \
  --report-format JUNIT-STEP --report-path "$report"
