# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4e812f3735b2b0b5f69a4cb02cc6efc5fec7898a
kustomize build ./platform/external-secrets-config --enable-helm
```
