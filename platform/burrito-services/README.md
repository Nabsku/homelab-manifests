# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout feeb72962ea1b1253b5a01b0a1fcc266a8f804cf
kustomize build ./platform/burrito-services --enable-helm
```
