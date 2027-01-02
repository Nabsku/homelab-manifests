# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5c6c15afb15a79b78c9ceb55db3ccf240fb0b2a4
kustomize build ./apps/web-tools --enable-helm
```
