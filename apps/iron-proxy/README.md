# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1644445368cbf2dbe79b88ceec5a2409da6ea860
kustomize build ./apps/iron-proxy --enable-helm
```
