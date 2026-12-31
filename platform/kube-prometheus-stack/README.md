# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 621cc05218723e0867208060e73dd75b86dcffd2
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
