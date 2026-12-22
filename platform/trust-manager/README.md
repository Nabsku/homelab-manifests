# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5349425bc59b8a7901c4d7759c1c533a71ec5317
kustomize build ./platform/trust-manager --enable-helm
```
