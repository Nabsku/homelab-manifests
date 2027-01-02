# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b26ef42db761cebf0272e0201f752149b76bc352
kustomize build ./apps/whisper-check --enable-helm
```
