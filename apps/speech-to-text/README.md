# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b59ab5269aabc245c5fa393881e4b637e6cc6053
kustomize build ./apps/speech-to-text --enable-helm
```
