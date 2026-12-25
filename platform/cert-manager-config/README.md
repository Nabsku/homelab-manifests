# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 83421bb19f3a1fb1d45b8f50263e4cc046baeac9
kustomize build ./platform/cert-manager-config --enable-helm
```
