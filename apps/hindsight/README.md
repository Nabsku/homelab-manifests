# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5d2e0d43fa3bc22ccf648e2616257942cf0bded6
kustomize build ./apps/hindsight --enable-helm
```
