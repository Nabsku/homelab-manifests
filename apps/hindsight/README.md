# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9e0fcaaf92a0cd32ca264b361f206cda7cace550
kustomize build ./apps/hindsight --enable-helm
```
