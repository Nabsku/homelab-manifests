# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5c0e0d68379089146ebe50144e83de6db271e566
kustomize build ./platform/kyverno-policies --enable-helm
```
