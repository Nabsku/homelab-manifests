# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2e9dac3389a6c31ef01ac08b693dd9e232c9524c
kustomize build ./apps/hermes-default --enable-helm
```
