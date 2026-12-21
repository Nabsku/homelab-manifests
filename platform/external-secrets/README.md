# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 465afc2979e43b0574cf7bd94a6fc1848bf32e3b
kustomize build ./platform/external-secrets --enable-helm
```
