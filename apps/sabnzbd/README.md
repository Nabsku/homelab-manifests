# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7520201b9472749ecc3d72b3ef3fd4490bd794c4
kustomize build ./apps/sabnzbd --enable-helm
```
