#!/usr/bin/env bash
# Run in the disposable lab directory with the workload kubeconfig.
set -euo pipefail

node=$1
device=$2
kubectl get nodes -o json | jq -e --arg node "$node" '[.items[].metadata.name] == [$node]' >/dev/null
root=$(cd "$(dirname "$0")/../../.." && pwd)
cp -R "$root/platform/longhorn" longhorn
# One node, no backup target, monitoring stack or Helm lifecycle jobs.
yq -i '
  del(.defaultBackupStore) |
  .metrics.serviceMonitor.enabled = false |
  .longhornGlobalManager.replicas = 1 |
  .persistence.createStorageClass = false |
  .defaultSettings.defaultReplicaCount = 1 |
  (.csi[] | select(tag == "!!int")) = 1
' longhorn/values.yaml
kustomize build --enable-helm longhorn | yq 'select(.kind != "Job")' - > install.yaml
kubectl create namespace longhorn-system
kubectl label namespace longhorn-system pod-security.kubernetes.io/enforce=privileged
lh=(kubectl -n longhorn-system)
"${lh[@]}" apply --server-side -f install.yaml
"${lh[@]}" rollout status ds/longhorn-manager --timeout=3m
"${lh[@]}" wait --for=create "nodes.longhorn.io/$node" --timeout=3m
patch=$(jq -nc --arg device "$device" '{spec:{disks:{"v2-disk":{
  allowScheduling:true, diskDriver:"aio", diskType:"block", path:$device, storageReserved:0
}}}}')
"${lh[@]}" patch nodes.longhorn.io "$node" --type=merge -p "$patch"
"${lh[@]}" wait --for='jsonpath={.status.diskStatus.v2-disk.conditions[?(@.type=="Schedulable")].status}=True' \
  "nodes.longhorn.io/$node" --timeout=3m
kubectl wait --for=create csidriver/driver.longhorn.io --timeout=3m
# The same patches select "standard" in kind and on the remote node.
yq '.metadata.name = "standard" | .parameters.numberOfReplicas = "1" | .reclaimPolicy = "Delete"' \
  "$root/platform/longhorn-config/storage-class-v2.yaml" | kubectl create -f -
