# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 446b21f8036fd7b722f64e14e2d39f69b08b80fa
kustomize build ./platform/prometheus-auth --enable-helm
```
