# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 40e0ccac054f8d1e54171a0fe7689839cd862fac
kustomize build ./apps/kubernetes-mcp --enable-helm
```
