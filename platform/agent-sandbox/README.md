# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c3bd8aae477794118d8a64c8bc352ffde08f350e
kustomize build ./platform/agent-sandbox --enable-helm
```
