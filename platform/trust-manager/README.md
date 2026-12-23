# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 82e16fedba5fb0d15a020aecea8c4d65eb204897
kustomize build ./platform/trust-manager --enable-helm
```
