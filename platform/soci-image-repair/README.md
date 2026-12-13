# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 97accc2e9856e89b8568da991c7d6255cfab5fe9
kustomize build ./platform/soci-image-repair --enable-helm
```
