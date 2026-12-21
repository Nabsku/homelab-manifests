# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e338194d4033c1845d1dec4368f04181bc55a78f
kustomize build ./apps/whisper-check --enable-helm
```
