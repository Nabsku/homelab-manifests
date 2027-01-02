# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 79c08e688e41573a313107afbea49b5b40ecbfb1
kustomize build ./platform/external-secrets --enable-helm
```
