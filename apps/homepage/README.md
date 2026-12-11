# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 65d357f7a4949ce286a1ba087ba2769a1f041adc
kustomize build ./apps/homepage --enable-helm
```
