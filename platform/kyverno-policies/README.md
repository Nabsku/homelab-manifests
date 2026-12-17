# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2f5241d9a6e91be9df2b858972065c2ca53344b8
kustomize build ./platform/kyverno-policies --enable-helm
```
