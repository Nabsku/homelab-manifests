# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0e4364a0b324054bb1f86b78b868bbdb8876f444
kustomize build ./platform/backblaze-metrics --enable-helm
```
