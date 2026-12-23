# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 326ee761b225e7ec5b5f8db08e5415196b3b4430
kustomize build ./apps/hermes-default --enable-helm
```
