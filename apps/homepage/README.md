# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a047fa3bcb83e12d5b49592ab7836c22772766e9
kustomize build ./apps/homepage --enable-helm
```
