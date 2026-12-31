# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ccb4f9bb1f2513c7bb446a32d9e784e6d24f117a
kustomize build ./platform/cert-manager --enable-helm
```
