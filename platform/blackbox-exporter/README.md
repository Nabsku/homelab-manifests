# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c09ddbd13d96716652ef476ac1e8c78ab825fd1b
kustomize build ./platform/blackbox-exporter --enable-helm
```
