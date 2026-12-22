# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a16541c9d9575e07f35f9cbd938152da8dad0d80
kustomize build ./apps/sonarr --enable-helm
```
