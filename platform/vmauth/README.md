# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 52f9cbb65c4521f4313c8fba7183bb49e33f8ca5
kustomize build ./platform/vmauth --enable-helm
```
