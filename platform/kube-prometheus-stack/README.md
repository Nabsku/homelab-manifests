# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 71a18741ebd0765670a51e151b603b0f54a6dc1a
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
