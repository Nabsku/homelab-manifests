# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a77b23ab4edab6b24df600a812f6f1ea10e68228
kustomize build ./apps/paperless --enable-helm
```
