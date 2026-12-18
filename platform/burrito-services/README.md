# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2f1477afbc9f014d6b64cd428656571a501fd5f3
kustomize build ./platform/burrito-services --enable-helm
```
