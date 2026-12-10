# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ade8b78fbcda369de3d6cb0adf19c331150137cd
kustomize build ./platform/cert-manager-config --enable-helm
```
