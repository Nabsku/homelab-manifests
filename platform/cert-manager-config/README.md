# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout fa516bf5b369a9d6fab708be8322765d25458ef1
kustomize build ./platform/cert-manager-config --enable-helm
```
