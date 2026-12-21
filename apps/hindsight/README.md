# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 156c8c4b08bd2744bb59157d3e4f85ecd0677991
kustomize build ./apps/hindsight --enable-helm
```
