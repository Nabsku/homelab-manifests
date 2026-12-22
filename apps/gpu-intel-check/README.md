# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d24b551efd14ca308ddd995f15643f0e9cf1f7d4
kustomize build ./apps/gpu-intel-check --enable-helm
```
