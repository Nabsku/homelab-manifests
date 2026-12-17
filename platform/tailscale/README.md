# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 579dc0634707dec19f8a81f0f7d8372ba6d1248a
kustomize build ./platform/tailscale --enable-helm
```
