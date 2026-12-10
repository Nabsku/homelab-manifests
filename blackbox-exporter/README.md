# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f7c1c838ad0ef963f1f49e05a79d0b68fb4f227f
kustomize build ./platform/blackbox-exporter --enable-helm
```
