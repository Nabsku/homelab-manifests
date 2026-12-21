# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout eadc5aeea309af64c3121627c5971870c668fcb7
kustomize build ./apps/radarr --enable-helm
```
