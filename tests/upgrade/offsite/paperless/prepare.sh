#!/usr/bin/env bash
set -euo pipefail

node=$(kubectl get nodes -o json | jq -er '
  if (.items | length) == 1 then .items[0].metadata.name else error("Expected one Talos node") end')
[[ $node == "$1" ]] || { echo "Unexpected storage node: $node" >&2; exit 1; }

# Talos shares this subtree with the kubelet, including Paperless subPath mounts.
image=$(yq -er '.spec.containers[0].image' "$(dirname "$0")/../smoke.yaml")
kubectl create -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: prepare-replay-storage
  namespace: kube-system
spec:
  restartPolicy: Never
  automountServiceAccountToken: false
  containers:
    - name: prepare
      image: $image
      command:
        - sh
        - -ec
        - |
          mkdir -p /scratch/paperless-data/data /scratch/paperless-data/media /scratch/paperless-db-1
          chown -R 1000:1000 /scratch/paperless-data
          chown 26:26 /scratch/paperless-db-1
      volumeMounts:
        - name: scratch
          mountPath: /scratch
  volumes:
    - name: scratch
      hostPath:
        path: /var/lib/kubelet/paperless-replay
        type: DirectoryOrCreate
YAML
kubectl create -f - <<YAML
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: standard
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
YAML
kubectl wait -n kube-system --for=jsonpath='{.status.phase}'=Succeeded pod/prepare-replay-storage --timeout=3m

for claim in paperless-data paperless-db-1; do
  size=5Gi
  if [[ $claim == paperless-data ]]; then size=20Gi; fi
  kubectl create -f - <<YAML
apiVersion: v1
kind: PersistentVolume
metadata:
  name: $claim
spec:
  accessModes: [ReadWriteOnce]
  capacity:
    storage: $size
  storageClassName: standard
  local:
    path: /var/lib/kubelet/paperless-replay/$claim
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - key: kubernetes.io/hostname
              operator: In
              values: [$node]
YAML
done
