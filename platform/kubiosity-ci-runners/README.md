# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c2635bee54de0f172fd131eb521bec902f466175
kustomize build ./platform/kubiosity-ci-runners --enable-helm
```
