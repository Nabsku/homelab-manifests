# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bd4f21da5d93f8fb68cc2843c2d8ab063ea13f39
kustomize build ./platform/prometheus-auth --enable-helm
```
