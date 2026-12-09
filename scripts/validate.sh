#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
kubernetes_version=1.37.3
# Pinned: later catalog revisions use regex escapes that kubeconform cannot compile.
crd_catalog='https://raw.githubusercontent.com/datreeio/CRDs-catalog/6ec4c804fcb9b0a90fec9dd468aa57b984be150a/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
# Vendored schemas in schemas/ cover CRDs whose catalog copy is older than the installed release.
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
done < <(find apps cluster platform -name '*.yaml' -type f | sort)

mkdir "$tmp/rendered"
"$root/scripts/render.sh" "$tmp/rendered"
rendered=("$tmp"/rendered/*.yaml)

kubeconform \
  -strict \
  -summary \
  -kubernetes-version "$kubernetes_version" \
  -skip "$skip_kinds" \
  -schema-location default \
  -schema-location "$root/schemas/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json" \
  -schema-location "$crd_catalog" \
  "${rendered[@]}" platform/cilium/bootstrap/*.yaml

# Settings in conftest.toml. The cluster Kustomization lists every Application.
conftest verify
conftest test cluster/kustomization.yaml "${source_files[@]}"

kyverno test policies/kyverno
# One file at a time: nested Kustomizations render some objects twice, which the CLI rejects.
for file in "${rendered[@]}"; do
  kyverno apply platform/kyverno-policies --resource "$file" --remove-color >"$tmp/kyverno.log" 2>&1 || {
    cat "$tmp/kyverno.log" >&2
    exit 1
  }
done

terraform_data="$tmp/terraform-data"
TF_DATA_DIR="$terraform_data" terraform -chdir=terraform/zitadel fmt -check -recursive
TF_DATA_DIR="$terraform_data" terraform -chdir=terraform/zitadel init -backend=false -input=false -lockfile=readonly -no-color
TF_DATA_DIR="$terraform_data" terraform -chdir=terraform/zitadel validate -no-color

gitleaks git --redact --no-banner

printf 'validation passed\n'
