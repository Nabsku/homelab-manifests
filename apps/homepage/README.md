# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 269ea01e0a38520f5855b1f6bb7e97d565e6579e
kustomize build ./apps/homepage --enable-helm
```
