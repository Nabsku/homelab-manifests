# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cdd5346ab9b7be64c9f9697b1326078ef68553be
kustomize build ./platform/burrito-services --enable-helm
```
