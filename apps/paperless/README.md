# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e9f56d5eafd34946b24c8cb608142d1c1b23cbc4
kustomize build ./apps/paperless --enable-helm
```
