# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 147256df0efeb6f317445d0e5a4a8bbcc384aad3
kustomize build ./platform/tuppr-upgrades --enable-helm
```
