# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 97ea6a18c7ab87494d9cc795ca6d3d941a3e3968
kustomize build ./platform/blackbox-exporter --enable-helm
```
