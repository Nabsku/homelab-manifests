# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 589db9ade9de85c2236da42534b8aa2e0e07bb93
kustomize build ./apps/iron-proxy --enable-helm
```
