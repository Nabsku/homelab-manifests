# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e5b4cf2d81bdb09210454cd9ee553ee395c67033
kustomize build ./apps/executor --enable-helm
```
