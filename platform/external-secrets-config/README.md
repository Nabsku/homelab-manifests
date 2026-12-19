# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cc476d93615b80ce2ddba4d32b0fe67c0da5b66f
kustomize build ./platform/external-secrets-config --enable-helm
```
