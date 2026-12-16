# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c42f840063409d81c3d01206f811e3d51cdaaa1e
kustomize build ./platform/chaski --enable-helm
```
