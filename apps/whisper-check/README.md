# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 086720b85768063c4f68e584a5c4e989102250e0
kustomize build ./apps/whisper-check --enable-helm
```
