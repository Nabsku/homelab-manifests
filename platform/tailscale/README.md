# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 567bea6d63e39e2767bc2ea06ac3ddc92076c7e9
kustomize build ./platform/tailscale --enable-helm
```
