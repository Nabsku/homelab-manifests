# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2d28ff4f5f0b543b77e24cc642c6d691cb9c2be9
kustomize build ./apps/hindsight --enable-helm
```
