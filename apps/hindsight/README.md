# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b24722c928ce4d45c1c4267f057c5d2b3ee1723f
kustomize build ./apps/hindsight --enable-helm
```
