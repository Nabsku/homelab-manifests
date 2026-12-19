# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e4947ddad7ae2161937abf2b835a31254a0beadd
kustomize build ./apps/hindsight --enable-helm
```
