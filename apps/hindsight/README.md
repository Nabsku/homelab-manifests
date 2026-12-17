# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f949b16d920e07ba3b015d170c38d198532a7e21
kustomize build ./apps/hindsight --enable-helm
```
