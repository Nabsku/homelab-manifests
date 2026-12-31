# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0f87871f5abf814a0a3f1f281b99008b43c74abc
kustomize build ./platform/tuppr --enable-helm
```
