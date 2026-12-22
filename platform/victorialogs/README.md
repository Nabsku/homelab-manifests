# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bd4171c5d93f6d25dfcdd9bfc5ea5c2465b1a221
kustomize build ./platform/victorialogs --enable-helm
```
