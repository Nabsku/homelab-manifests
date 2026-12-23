# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 89ce8beab2001dbff7b734038d80c8acdbc6ee3e
kustomize build ./platform/cert-manager-config --enable-helm
```
