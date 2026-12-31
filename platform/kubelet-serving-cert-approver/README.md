# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 122fa2eaef1a7e47d4485926a5960edbcb34571d
kustomize build ./platform/kubelet-serving-cert-approver --enable-helm
```
