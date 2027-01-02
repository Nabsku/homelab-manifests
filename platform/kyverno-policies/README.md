# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 594a28e338dc89a2a0c46a4bfb136e824771018e
kustomize build ./platform/kyverno-policies --enable-helm
```
