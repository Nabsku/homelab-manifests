# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 98358b9d51360fe0ffc3f19f1afbf1457c1ea4d9
kustomize build ./apps/wanderer --enable-helm
```
