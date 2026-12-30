# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 999a09907ae8caa0a3842d37eacfabee8cae670a
kustomize build ./platform/victorialogs --enable-helm
```
