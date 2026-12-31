# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 328c3f135c9c2840cdc949589f9c21f655af8ccf
kustomize build ./apps/kubernetes-mcp --enable-helm
```
