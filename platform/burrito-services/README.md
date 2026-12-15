# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 69374e2240f8cd627c89fa5654d47845658b1c4d
kustomize build ./platform/burrito-services --enable-helm
```
