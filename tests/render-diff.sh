#!/usr/bin/env bash
# Exercise the comparison on a committed base, including entire missing roots.
set -euo pipefail
repo=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p scripts apps/old platform/keep cluster
cp "$repo/scripts/"{render.sh,image-list.sh} scripts/
for root in apps/old platform/keep; do
  echo "name: ${root##*/}" >"$root/app.yaml"
  echo 'resources: [objects.yaml]' >"$root/kustomization.yaml"
  cat >"$root/objects.yaml" <<'YAML'
apiVersion: v1
kind: ConfigMap
metadata: {name: config}
---
apiVersion: v1
kind: Secret
metadata: {name: credentials}
data: {other: YWJjZA==}
stringData: {key: not-for-publication}
YAML
done
mkdir -p apps/web-blue/child apps/web
echo 'name: web' >apps/web/app.yaml
echo 'name: blue' >apps/web-blue/app.yaml
cp apps/old/kustomization.yaml apps/web-blue/child/
cat >apps/web-blue/child/objects.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: {name: api}
spec:
  template:
    spec:
      containers: [{name: app, image: example:v1}]
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: worker, labels: {version: old}}
spec: {template: {metadata: {labels: {app: worker}}}}
YAML
mkdir -p platform/cilium/bootstrap
echo 'spec: {containers: [{image: net:v1}]}' >platform/cilium/bootstrap/net.yaml
touch cluster/.keep
git add .
git -c user.name=test -c user.email=test@example.org commit -qm base
export BASE=HEAD
rm platform/cilium/bootstrap/net.yaml
bash "$repo/scripts/render-diff.sh"
test -f .cache/render-diff/images.txt
test ! -s .cache/render-diff/images.txt
mv apps/old apps/new
echo 'name: new' >apps/new/app.yaml
sed 's/not-for-publication/changed-private-value/' apps/new/objects.yaml >platform/keep/objects.yaml
sed -i.bak 's/example:v1/example:v2/;s/version: old/version: new/' apps/web-blue/child/objects.yaml
echo 'spec: {containers: [{image: net:v2}, {image: example:v2}]}' >platform/cilium/bootstrap/net.yaml
bash "$repo/scripts/render-diff.sh"
printf 'example:v2\nnet:v2\n' | diff -u - .cache/render-diff/images.txt
cd .cache/render-diff
diff -u - changes.tsv <<'EXPECTED'
apps-new	added	ConfigMap_cluster_config
apps-new	added	Secret_cluster_credentials
apps-old	removed	ConfigMap_cluster_config
apps-old	removed	Secret_cluster_credentials
apps-web-blue-child	changed	Deployment_cluster_api
apps-web-blue-child	changed	Deployment_cluster_worker
EXPECTED
printf 'apps-web-blue-child\tDeployment_cluster_api\n' | diff -u - restarts.tsv
printf 'blue\nnew\nold\n' | diff -u - promotions.txt
grep -q redacted diff.patch
if grep -Eq 'not-for-publication|changed-private-value|YWJjZA==' diff.patch; then exit 1; fi

# A failed restart projection cannot be treated as an unchanged pod template.
cd "$tmp"
yq() {
  if [[ $1 == .spec.template ]]; then return 2; fi
  command yq "$@"
}
export -f yq
status=0
bash "$repo/scripts/render-diff.sh" || status=$?
test "$status" = 2
