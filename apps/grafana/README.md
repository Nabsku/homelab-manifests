# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 02dee8b8a336c0eefb3b3d73700e49dfced64208
kustomize build ./apps/grafana --enable-helm
```
