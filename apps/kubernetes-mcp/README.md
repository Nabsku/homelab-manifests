# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2574c99fdc77663fcdf2e6530c4188a3f5e037b5
kustomize build ./apps/kubernetes-mcp --enable-helm
```
