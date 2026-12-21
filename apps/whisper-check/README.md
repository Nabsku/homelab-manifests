# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9c3f1f3674a224e4f172d5c3f1152160f24a2d62
kustomize build ./apps/whisper-check --enable-helm
```
