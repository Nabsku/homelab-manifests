# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a1e374cf861abf46707afffd8dd5d57814eda941
kustomize build ./platform/vector --enable-helm
```
