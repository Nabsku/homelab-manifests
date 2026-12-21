# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bd7e30811f960756bb0b9a4698e3b50aa8f51f21
kustomize build ./apps/paperless --enable-helm
```
