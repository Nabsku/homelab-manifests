# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6af3b4b3dd3321c46c5c469b1090564490bbc9c7
kustomize build ./apps/hindsight-rehearsal --enable-helm
```
