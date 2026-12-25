# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d6802027cdf94d0453e84395fb26aadda1f98f49
kustomize build ./apps/hermes-default --enable-helm
```
