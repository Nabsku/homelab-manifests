# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2b163347e75792efc152b6759f55821a2af87270
kustomize build ./platform/kyverno-policies --enable-helm
```
