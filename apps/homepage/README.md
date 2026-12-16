# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ad10d390aad795723339aa4eb5732ebc15a7e051
kustomize build ./apps/homepage --enable-helm
```
