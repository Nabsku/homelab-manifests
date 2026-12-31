# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 556661a6926b418b0050a09f0cafa8cd504285d2
kustomize build ./apps/hermes-default --enable-helm
```
