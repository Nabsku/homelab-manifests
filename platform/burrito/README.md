# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9edbee701cf2d28f301d4ff274cce427167c9292
kustomize build ./platform/burrito --enable-helm
```
