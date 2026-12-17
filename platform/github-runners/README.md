# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7a58825e4317290f77acfe8f8b76a6f9f906df64
kustomize build ./platform/github-runners --enable-helm
```
