# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0dbf01e147dd7d59625224b5601a4e9c22476335
kustomize build ./platform/burrito-services --enable-helm
```
