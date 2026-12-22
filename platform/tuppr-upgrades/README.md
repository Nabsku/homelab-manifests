# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 86e7e1f44005ece9718e4db756f6fbb66c018e8b
kustomize build ./platform/tuppr-upgrades --enable-helm
```
