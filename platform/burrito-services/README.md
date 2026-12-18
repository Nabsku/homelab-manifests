# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c5acf344b1913ad4f0c711ee6c6280908f4b1950
kustomize build ./platform/burrito-services --enable-helm
```
