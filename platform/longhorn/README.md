# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a66834b3633e624141e4a2cc36dcbb6b8db2529f
kustomize build ./platform/longhorn --enable-helm
```
