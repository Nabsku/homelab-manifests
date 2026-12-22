# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5ccbea5d72ef0ac4b014b462176f0fa8b60e2f4d
kustomize build ./platform/vmauth --enable-helm
```
