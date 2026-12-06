#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
kubernetes_version=1.36.6
# Pinned: later catalog revisions use regex escapes that kubeconform cannot compile.
crd_catalog='https://raw.githubusercontent.com/datreeio/CRDs-catalog/6ec4c804fcb9b0a90fec9dd468aa57b984be150a/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
# Kinds without a usable published schema.
skip_kinds='CustomResourceDefinition,ValidatingAdmissionPolicy,ValidatingAdmissionPolicyBinding,GatewayClass,Gateway,AutoscalingRunnerSet,ProxyClass,ProxyGroup,ProxyGroupPolicy,TerraformLayer,TerraformRepository'

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$root"

source_files=()
while IFS= read -r file; do
  documents="$(yq eval-all '[document_index] | length' "$file")"
  if [[ "$documents" != 1 ]]; then
    printf '%s: expected one YAML document, found %s\n' "$file" "$documents" >&2
    exit 1
  fi
  case "${file##*/}" in
    kustomization.yaml | values*.yaml) ;;
    *) source_files+=("$file") ;;
  esac
done < <(find apps platform -name '*.yaml' -type f | sort)

# Helm downloads charts next to each Kustomization, so render from a copy.
cp -R apps platform "$tmp/"
rendered=()
while IFS= read -r kustomization; do
  directory="${kustomization%/kustomization.yaml}"
  output="$tmp/render-${directory//\//-}.yaml"
  printf 'render: %s\n' "$directory"
  kustomize build "$tmp/$directory" --enable-helm --helm-kube-version "$kubernetes_version" >"$output"
  rendered+=("$output")
done < <(find apps platform -name kustomization.yaml -type f | sort)

kubeconform \
  -strict \
  -summary \
  -kubernetes-version "$kubernetes_version" \
  -skip "$skip_kinds" \
  -schema-location default \
  -schema-location "$crd_catalog" \
  "${rendered[@]}" platform/cilium/bootstrap/*.yaml

conftest verify --policy policies
conftest test --policy policies "${source_files[@]}"
# Chart-rendered Secrets are allowed; repository files were checked above without this exception.
printf '%s\n' '{"homelab_validation":{"origin":"upstream-helm"}}' >"$tmp/chart-origin.json"
conftest test --policy policies --data "$tmp/chart-origin.json" "${rendered[@]}"

gitleaks git --redact --no-banner

printf 'validation passed\n'
