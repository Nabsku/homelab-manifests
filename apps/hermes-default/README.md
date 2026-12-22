# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8e6b429b0b1171e8eb532b1f20838a2e971f8bc5
kustomize build ./apps/hermes-default --enable-helm
```
