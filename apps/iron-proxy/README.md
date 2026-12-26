# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 264ee730b008ea8f2e17cf362080ea749b7bcf6c
kustomize build ./apps/iron-proxy --enable-helm
```
