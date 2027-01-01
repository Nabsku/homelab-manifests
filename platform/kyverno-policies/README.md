# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 993ed9fa4e9a5bb9a3f04068445080e998aec7a0
kustomize build ./platform/kyverno-policies --enable-helm
```
