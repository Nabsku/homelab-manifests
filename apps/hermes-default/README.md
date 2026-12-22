# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 05758b774ab515fc660f2320b19995179be83bff
kustomize build ./apps/hermes-default --enable-helm
```
