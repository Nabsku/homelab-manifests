# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 93eeda8fe29448ffd419e852a495043d2d16d43d
kustomize build ./apps/digarr --enable-helm
```
