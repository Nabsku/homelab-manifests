# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0b4e271e2a872578d04ad2ad7a39f0e3d1a25756
kustomize build ./apps/sabnzbd --enable-helm
```
