# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bd5f02a99a6b5636676c56b338682dedad173fad
kustomize build ./apps/prowlarr --enable-helm
```
