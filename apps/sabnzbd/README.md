# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f04bd7d762fe73921681c5e4c9fcbfae8760b8a9
kustomize build ./apps/sabnzbd --enable-helm
```
