# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c906dea589ea6b5589c2452a3f39199b2fd202a7
kustomize build ./apps/hindsight --enable-helm
```
