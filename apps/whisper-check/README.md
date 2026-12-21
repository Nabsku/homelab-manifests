# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 11a93a75627a27b9c154c18d77baa845acd1301c
kustomize build ./apps/whisper-check --enable-helm
```
