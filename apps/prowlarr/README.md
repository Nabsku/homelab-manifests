# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 67fe55385f7f0b7ff17754fd1ac48fd572e45480
kustomize build ./apps/prowlarr --enable-helm
```
