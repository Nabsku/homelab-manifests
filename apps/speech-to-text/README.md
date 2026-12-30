# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e24ba1fbc28baf4a63e27826f3e6b7acb339324a
kustomize build ./apps/speech-to-text --enable-helm
```
