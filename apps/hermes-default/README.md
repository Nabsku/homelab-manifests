# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout abcd3f598d87b5a376534f43f5bd1a2abc757ab8
kustomize build ./apps/hermes-default --enable-helm
```
