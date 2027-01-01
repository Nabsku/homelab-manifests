# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 11648717d1e82fa5b773c409502b6f16eb74b561
kustomize build ./apps/kubernetes-mcp --enable-helm
```
