# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6c611563bc7aad1d966db07f8250ca40e24ed614
kustomize build ./apps/hermes-default --enable-helm
```
