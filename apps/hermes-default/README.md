# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 35bd7924998ead2abc87dc7dcbfabb76e96dc09a
kustomize build ./apps/hermes-default --enable-helm
```
