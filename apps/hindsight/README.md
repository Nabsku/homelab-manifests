# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f65c3c5829ccdc7eab29fb99185c356b3a0fa80d
kustomize build ./apps/hindsight --enable-helm
```
