# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout adf7fa0016205e4e9536be7694fb72bd1c9147fc
kustomize build ./apps/hermes-default --enable-helm
```
