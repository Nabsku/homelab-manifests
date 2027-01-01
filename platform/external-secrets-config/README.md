# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout fa94a2da240000fa3cd5403198e9853fda36f47d
kustomize build ./platform/external-secrets-config --enable-helm
```
