# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 91c45211dbe48312e0db166da0765bf9a62bd296
kustomize build ./platform/cilium --enable-helm
```
