# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 974f6d98caeb5055eb0e6c6babb672a3c03f29ac
kustomize build ./platform/agent-sandbox --enable-helm
```
