# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8d32ac444a4fc6559ce85a6e52d4d5c809e0020c
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
