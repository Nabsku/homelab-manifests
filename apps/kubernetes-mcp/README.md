# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e7e9c7c714fceafee832007a6ffb5ede57f88372
kustomize build ./apps/kubernetes-mcp --enable-helm
```
