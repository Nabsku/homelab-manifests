# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b1e511f4e78187409a4115164264bf8ce10a386c
kustomize build ./apps/paperless --enable-helm
```
