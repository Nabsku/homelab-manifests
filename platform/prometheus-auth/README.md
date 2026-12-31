# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5a9775736187635a1e3fa6bfcd9c274d444b04a5
kustomize build ./platform/prometheus-auth --enable-helm
```
