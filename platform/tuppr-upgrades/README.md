# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bc27edc6f2223ee1b169450cb14b33478db4fb31
kustomize build ./platform/tuppr-upgrades --enable-helm
```
