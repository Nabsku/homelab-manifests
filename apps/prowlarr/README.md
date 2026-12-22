# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cea7018cb41700914ee447f0ddc4e2ff3179c322
kustomize build ./apps/prowlarr --enable-helm
```
