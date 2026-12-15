# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f0b2a6ab2d91854413f0db2521fe245097e844e4
kustomize build ./apps/sabnzbd --enable-helm
```
