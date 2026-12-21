# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 02a75a2a49dc8c0eb638947538f872009e23243e
kustomize build ./apps/hermes-default --enable-helm
```
