#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$root"

for stack in \
  infrastructure/terraform \
  infrastructure/terraform-proxmox-access \
  infrastructure/terraform-unifi; do
  terraform_data="$tmp/terraform-data-${stack##*/}"
  TF_DATA_DIR="$terraform_data" terraform -chdir="$stack" fmt -check -recursive
  TF_DATA_DIR="$terraform_data" terraform -chdir="$stack" init -backend=false -input=false -lockfile=readonly -no-color
  TF_DATA_DIR="$terraform_data" terraform -chdir="$stack" validate -no-color
done
terraform -chdir=infrastructure/modules fmt -check -recursive

tflint --recursive --format=compact
trivy config --quiet --misconfig-scanners terraform --severity HIGH,CRITICAL --exit-code 1 .

export ANSIBLE_COLLECTIONS_PATH="$tmp/collections"
export ANSIBLE_CONFIG="$root/infrastructure/ansible/ansible.cfg"
ansible-galaxy collection install --requirements-file infrastructure/ansible/requirements.yml --collections-path "$ANSIBLE_COLLECTIONS_PATH"
for playbook in infrastructure/ansible/playbooks/*.yml; do
  ansible-playbook --syntax-check --inventory infrastructure/ansible/inventory/hosts.yaml "$playbook"
done

printf 'infrastructure validation passed\n'
