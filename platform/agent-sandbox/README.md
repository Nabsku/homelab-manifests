# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ad6b804b8d02e0af4e4d6fc807ce2277ad1f0e74
kustomize build ./platform/agent-sandbox --enable-helm
```
