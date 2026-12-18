# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bcd69a5682527bfe6009f26b3e051b4586a6c851
kustomize build ./platform/longhorn --enable-helm
```
