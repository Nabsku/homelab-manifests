# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 146be6cdeee5922216bee5cd8f4e4d451264fe56
kustomize build ./platform/cilium --enable-helm
```
