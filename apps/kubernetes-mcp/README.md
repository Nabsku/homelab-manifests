# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 263444b7e13f7b3296c536af77fdc9be25d56d64
kustomize build ./apps/kubernetes-mcp --enable-helm
```
