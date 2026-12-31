# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c62476bcc2e8b8bf3f785bd3d9e91e082edb3c7e
kustomize build ./platform/tuppr --enable-helm
```
