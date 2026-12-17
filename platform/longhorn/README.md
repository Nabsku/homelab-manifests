# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 11f3e51d416a0c5febc0c7bbadb3c7ac50c260a9
kustomize build ./platform/longhorn --enable-helm
```
