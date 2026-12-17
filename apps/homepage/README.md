# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a3e3a8977f6bf8552d26671d205ec24532a86017
kustomize build ./apps/homepage --enable-helm
```
