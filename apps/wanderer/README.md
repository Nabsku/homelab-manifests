# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 45909959800fc4b6a8f6767bb4afc5ee73758ed8
kustomize build ./apps/wanderer --enable-helm
```
