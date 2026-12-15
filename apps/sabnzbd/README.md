# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6860d6efaae6dcd2a5076f3046439bbe73d0bd7c
kustomize build ./apps/sabnzbd --enable-helm
```
