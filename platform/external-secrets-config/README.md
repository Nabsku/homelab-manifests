# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7c051576b3059779fd909cccf54f861d09cc1608
kustomize build ./platform/external-secrets-config --enable-helm
```
