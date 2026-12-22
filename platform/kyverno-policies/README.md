# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ce358d9a8e25f82b5e2b6853d110cc8f75275593
kustomize build ./platform/kyverno-policies --enable-helm
```
