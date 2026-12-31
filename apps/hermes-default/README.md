# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 61d84691ec6d5969dcd00b655a462771f189bce4
kustomize build ./apps/hermes-default --enable-helm
```
