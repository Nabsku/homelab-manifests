# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 91e7fad32069dc4b9dbbeadb77f071f9ed262dee
kustomize build ./platform/burrito-services --enable-helm
```
