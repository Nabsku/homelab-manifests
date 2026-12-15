# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 20a45d97042100bbe9a09adea012a5e0788bc012
kustomize build ./platform/burrito-services --enable-helm
```
