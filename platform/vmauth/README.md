# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0ea47bd7dc8cd3efbe073354558c6f69135b7ce2
kustomize build ./platform/vmauth --enable-helm
```
