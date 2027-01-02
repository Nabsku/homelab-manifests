# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b916335729c6e028530a6c2781673b94541edd6c
kustomize build ./apps/sonarr --enable-helm
```
