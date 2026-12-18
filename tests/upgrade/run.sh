#!/usr/bin/env bash
# From the repository root: mise exec -- bash tests/upgrade/run.sh BASE HEAD COMPONENT [rendered]
set -euo pipefail

baseline=$(git rev-parse --verify --end-of-options "${1:?missing base revision}^{commit}")
candidate=$(git rev-parse --verify --end-of-options "${2:?missing candidate revision}^{commit}")
component=${3:?missing component}
bootstrap=$baseline
app_path=
mode=source
case "$component" in
  argocd|cloudnative-pg) ;;
  apps/*|platform/*)
    app_path=$component
    mode=${4:-source}
    app=$(bash tests/upgrade/select.sh "$baseline" "$candidate" "$mode" |
      jq -ce --arg path "$app_path" '.[] | select(.path == $path)') || {
      echo "No supported replay selected for $app_path" >&2
      exit 1
    }
    component=$(jq -er .name <<<"$app")
    namespace=$(jq -er .namespace <<<"$app")
    bootstrap=$(git rev-parse HEAD)
    ;;
  cloudnative-pg-promotion)
    component=cloudnative-pg
    mode=rendered
    bootstrap=$(git rev-parse HEAD)
    manifest="platform/$component/manifest.yaml"
    if [[ $(git rev-parse --verify "$baseline:$manifest") == "$(git rev-parse --verify "$candidate:$manifest")" ]]; then
      echo "No rendered change in $manifest" >&2
      exit 1
    fi
    ;;
  *) echo "Unsupported component: $component" >&2; exit 1 ;;
esac
controller_image() {
  if [[ $mode == rendered ]]; then
    git show "$1:$manifest" | yq -er -N 'select(.kind == "Deployment" and .metadata.name == "cloudnative-pg") |
      .spec.template.spec.containers[] | select(.name == "manager") | .image' -
    return
  fi
  git show "$1:platform/$component/values.yaml" | yq -e '(.controller.image // .image) | .repository + ":" + .tag'
}

report=$(mktemp -d)
echo "Report directory: $report"
if [[ -n ${GITHUB_OUTPUT:-} ]]; then
  echo "report=$report" >> "$GITHUB_OUTPUT"
fi
if [[ -n $app_path || $mode == rendered ]]; then
  printf 'base=%s\ncandidate=%s\nbootstrap=%s\n' "$baseline" "$candidate" "$bootstrap" > "$report/revisions.txt"
fi
if [[ -n $app_path ]]; then
  echo "$app_path ($mode): $candidate"
  echo "path=$app_path" >> "$report/revisions.txt"
  cp "$app_path/app.yaml" "$report/"
  # Historical installs can predate app.yaml. Only a validated transition replaces it.
  if [[ $mode == source ]] && ! git diff --quiet "$baseline" "$candidate" -- "$app_path/app.yaml"; then
    git show "$candidate:$app_path/app.yaml" > "$report/app.yaml"
  fi
  overrides=$(yq '.spec.ignoreDifferences != null or .spec.syncPolicy != null' "$report/app.yaml")
  test_file=replay
  args=(--values "$report/app.yaml" --set-string "path=$app_path,namespace=$namespace")
  if [[ -f $app_path/replay.yaml ]]; then
    cp "$app_path/replay.yaml" "$report/"
    args+=(--values "$report/replay.yaml")
  fi
else
  baseline_image=$(controller_image "$baseline")
  candidate_image=$(controller_image "$candidate")
  echo "$component: $baseline ($baseline_image) -> $candidate ($candidate_image)"
  test_file=$component
  args=(--set-string "baselineImage=$baseline_image,candidateImage=$candidate_image")
fi

offsite=${5:-}
if [[ -n $offsite ]]; then
  [[ -n $app_path && $(jq -r .replay <<<"$app") == offsite &&
     $mode == rendered && $offsite == /* && -s $offsite ]] ||
    { echo "Expected a disposable kubeconfig for an enrolled offsite replay" >&2; exit 1; }
  export REPLAY_REPORT="$report"
fi
work=$(mktemp -d)
export KUBECONFIG="${offsite:-$work/config}"
name=argo-upgrade-$(basename "$work" | tr '[:upper:].' '[:lower:]-')
cleanup() {
  if [[ $? -ne 0 && -s $KUBECONFIG ]]; then
    kubectl get pods,applications -A -o wide > "$report/status.txt" || true
    kubectl get events -A --sort-by=.metadata.creationTimestamp > "$report/events.txt" || true
  fi
  if [[ -z $offsite && -n ${cluster_started:-} ]]; then
    kind delete cluster --name "$name" --kubeconfig "$KUBECONFIG" || return 1
  fi
  rm -rf "$work"
}
trap cleanup EXIT

git archive "$bootstrap" platform/argocd cluster/{applications,projects}/argocd.yaml | tar -x -C "$work"
cp tests/upgrade/overlay.yaml "$work/"
cp "tests/upgrade/$test_file.yaml" "$work/chainsaw-test.yaml"
project="cluster/projects/$component.yaml"
if [[ $app_path == apps/paperless ]]; then
  # Cold offsite provisioning and image pulls took just over two minutes
  # before Paperless started. Keep the usual three minutes for readiness.
  if [[ -n $offsite ]]; then
    yq -i '.spec.steps[] |= with(select(.name == "install"); .timeouts.assert = "5m")' "$work/chainsaw-test.yaml"
  fi
  # Production replays use the deployed operator, not the proposal branch's copy.
  if [[ $mode == rendered ]]; then
    git show "$baseline:platform/cloudnative-pg/manifest.yaml" > "$work/cnpg.yaml"
  else
    git archive "$bootstrap" platform/cloudnative-pg | tar -x -C "$work"
    kustomize build --enable-helm "$work/platform/cloudnative-pg" > "$work/cnpg.yaml"
    # The downloaded chart bundles Chainsaw tests that delete cnpg-system.
    rm -rf "$work/platform/cloudnative-pg"
  fi
fi
if [[ -n $app_path && -f tests/upgrade/checks/$component.sh ]]; then
  cp "tests/upgrade/checks/$component.sh" "$work/check.sh"
fi
if [[ -n $offsite && -f tests/upgrade/offsite/$component/check.sh ]]; then
  cp "tests/upgrade/offsite/$component/check.sh" "$work/check-offsite.sh"
fi
# Plain source installs need only Argo CD's render.
if [[ -n $app_path && ( $mode == rendered || $overrides == true ) ]]; then
  if [[ $mode == rendered ]]; then
    git show "$candidate:$app_path/manifest.yaml" > "$work/rendered.yaml"
  else
    # Remove downloaded charts before Chainsaw discovers bundled tests.
    mkdir "$work/source"
    git archive "$candidate" "$app_path" | tar -x -C "$work/source"
    kustomize build --enable-helm "$work/source/$app_path" > "$work/rendered.yaml"
    rm -rf "$work/source"
  fi
  export ROLLOUTS_JSON="$report/rollouts.json"
  yq -o=json -N 'select(.kind == "Rollout")' "$work/rendered.yaml" |
    jq -se --arg namespace "$namespace" --argjson app "$(yq -o=json "$report/app.yaml")" \
      -f tests/upgrade/rollouts.jq > "$ROLLOUTS_JSON"
  yq -i '.spec.steps[0].try[0].apply.resource.spec *= load(strenv(ROLLOUTS_JSON)).overrides' "$work/chainsaw-test.yaml"
  if jq -e '.rollouts | length > 0' "$ROLLOUTS_JSON" >/dev/null; then
    if [[ -n ${GITHUB_OUTPUT:-} ]]; then
      echo "rollouts=true" >> "$GITHUB_OUTPUT"
    fi
    cp tests/upgrade/check-rollouts.sh "$work/"
    git archive "$bootstrap" platform/argo-rollouts | tar -x -C "$work"
    # Blue-green needs neither Prometheus nor the amd64-only Gateway plugin.
    chart="$work/platform/argo-rollouts"
    yq -i 'del(.controller.trafficRouterPlugins, .controller.metrics)' "$chart/values.yaml"
    yq -i 'del(.resources, .configurations, .configMapGenerator)' "$chart/kustomization.yaml"
    kustomize build --enable-helm "$chart" > "$work/rollouts.yaml"
    rm -rf "$chart"
  fi
fi
if [[ $mode == rendered ]]; then
  # Rendered branches contain no AppProjects.
  git show "$bootstrap:$project" > "$work/$project"
  if [[ -n $app_path ]]; then
    # Give Argo CD a Kustomization for the same kind patches as the source replay.
    repo="$work/replay"
    manifest="$app_path/manifest.yaml"
    git init -q "$repo"
    mkdir -p "$repo/$app_path"
    echo 'resources: [manifest.yaml]' > "$repo/$app_path/kustomization.yaml"
    if [[ -f $report/replay.yaml ]]; then
      mkdir "$work/compare"
      yq '.kustomize | .resources = ["manifest.yaml"]' "$report/replay.yaml" > "$work/compare/kustomization.yaml"
    fi
    for rev in "$baseline" "$candidate"; do
      git cat-file blob "$rev:$manifest" > "$repo/$manifest"
      if [[ -d $work/compare ]]; then
        cp "$repo/$manifest" "$work/compare/manifest.yaml"
        kustomize build "$work/compare" > "$work/$rev.yaml"
      fi
      git -C "$repo" add "$app_path"
      git -C "$repo" -c user.name=replay -c user.email=replay@example.invalid commit --no-gpg-sign -qm "$rev"
      blob=$(git rev-parse "$rev:$manifest")
      test "$(git -C "$repo" rev-parse "HEAD:$manifest")" = "$blob"
      printf 'original=%s blob=%s replay=%s\n' "$rev" "$blob" "$(git -C "$repo" rev-parse HEAD)" >> "$report/revisions.txt"
    done
    if [[ -d $work/compare ]] && cmp -s "$work/$baseline.yaml" "$work/$candidate.yaml"; then
      yq -e 'select(.kind == "Deployment") | .metadata.name' "$work/$baseline.yaml" >/dev/null
      echo "$app_path: no testable changes after replay patches; upgrade skipped" | tee -a "$report/revisions.txt"
      exit 0
    fi
    baseline=$(git -C "$repo" rev-parse HEAD^)
    candidate=$(git -C "$repo" rev-parse HEAD)
    yq -i '(.spec.sourceRepos[] | select(. == "https://github.com/Nabsku/homelab-manifests.git")) = "file:///tmp/replay.git"' "$work/$project"
    args+=(--set-string "repoURL=file:///tmp/replay.git,initial=$baseline")
  else
    cp "$work/$project" "$work/candidate-project.yaml"
  fi
elif [[ -n $app_path ]]; then
  # Source PRs install the candidate from scratch, including its AppProject.
  git show "$candidate:$project" > "$work/$project"
  args+=(--set-string "initial=$candidate")
  yq -i 'del(.spec.steps[] | select(.name == "upgrade"))' "$work/chainsaw-test.yaml"
else
  git show "$baseline:$project" > "$work/$project"
  git show "$candidate:$project" > "$work/candidate-project.yaml"
fi
if [[ $mode == rendered && -z $app_path ]]; then
  git show "$baseline:platform/kube-prometheus-stack/manifest.yaml" |
    yq -e --from-file tests/upgrade/podmonitor.yq - > "$work/podmonitor.yaml"
  yq -i '(.spec.steps[].try[] | select(.create.resource.kind == "Application") | .create.resource.spec.source) |=
    (del(.kustomize) | .directory.include = "manifest.yaml")' "$work/chainsaw-test.yaml"
fi
if [[ $component == argocd ]]; then
  url=$(git show "$candidate:platform/argocd/values.yaml" | yq -er '.configs.cm.url')
  args+=(--set-string "candidateURL=$url")
fi
cd "$work"
# Neither External Secrets nor the Grafana operator is installed in kind.
BASELINE="$bootstrap" yq '.spec.source.targetRevision = strenv(BASELINE) |
    .spec.source.kustomize = load("overlay.yaml")' cluster/applications/argocd.yaml > application.yaml
cat overlay.yaml >> platform/argocd/kustomization.yaml
kustomize build --enable-helm platform/argocd > bootstrap.yaml

if [[ -z $offsite ]]; then
  cluster_started=true
  kind create cluster --name "$name" --kubeconfig "$KUBECONFIG"
fi
kubectl create namespace argocd
kubectl create namespace monitoring
if [[ -f rollouts.yaml ]]; then
  kubectl create namespace argo-rollouts
  kubectl apply --server-side -f rollouts.yaml
  kubectl -n argo-rollouts rollout status deployment/argo-rollouts --timeout=3m
fi
if [[ -n $app_path && $namespace != monitoring && $namespace != argocd ]]; then
  kubectl create namespace "$namespace"
fi
if [[ $mode == rendered && -z $app_path ]]; then
  kubectl apply --server-side -f podmonitor.yaml
fi
kubectl apply --server-side -f bootstrap.yaml
if [[ -f cnpg.yaml ]]; then
  kubectl create namespace cnpg-system
  # kind has no Prometheus operator.
  yq 'select(.kind != "PodMonitor")' cnpg.yaml | kubectl -n cnpg-system apply --server-side -f -
  kubectl -n cnpg-system rollout status deployment/cloudnative-pg --timeout=3m
fi
# Fresh CRDs can still have null conditions, which kubectl wait treats as an error.
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=3m
kubectl wait --for=condition=Established crd/appprojects.argoproj.io crd/applications.argoproj.io
if [[ $mode == rendered && -n $app_path ]]; then
  kubectl -n argocd rollout status deployment/argocd-repo-server --timeout=3m
  git -C "$repo" bundle create - --all |
    kubectl -n argocd exec -i deploy/argocd-repo-server -c repo-server -- \
      sh -ec 'cat > /tmp/replay.bundle; git clone --bare /tmp/replay.bundle /tmp/replay.git'
fi
# Discover the new APIs without reusing the pre-bootstrap discovery cache.
kubectl --cache-dir="$work/discovery" apply -f cluster/projects/ -f application.yaml
chainsaw test --test-dir . --namespace argocd --skip-delete \
  --set-string "baseline=$baseline,candidate=$candidate" \
  "${args[@]}" \
  --report-format JUNIT-STEP --report-path "$report"
