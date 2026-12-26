# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6f1f2c91afb3f32c4172bca9ea217ab326fcc2e6
kustomize build ./apps/hermes-default --enable-helm
```
