# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 94775ca8e01d545293e28ae51f1534a26a03c600
kustomize build ./platform/agent-sandbox --enable-helm
```
